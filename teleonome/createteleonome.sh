#!/bin/bash
# createteleonome.sh - turns a freshly imaged Raspberry Pi into a Teleonome (2026-12-18).
#
# Replaces the old interactive CreateTeleonome.sh (digitalgeppettowebapp). Modelled on AnnabelleTeleonome, the complete
# Teleonome, and on PaulaUploader/provision-pi.sh. Nothing is asked: everything comes as options, so the factory can
# run it over SSH and show its output (the "== STEP n/N name ==" lines are its progress). Safe to run again: each step
# checks what is already there.
#
# Before: Raspberry Pi OS Lite 64-bit (Trixie) imaged with Raspberry Pi Imager - user pi, SSH on, the house WiFi, and
# (for the factory) the factory's public key. Then, on the Pi, as pi:
#
#   ./createteleonome.sh --name MyGreenhouse --bundle ~/bundle --sperm ~/bundle/sperms/MyGreenhouse.sperm \
#                        --secret-file ~/bundle/SecretKey --second-wifi MySensorsWiFi --reboot
#
# Options:
#   --name NAME              the Teleonome's name (letters, digits, _)                                required
#   --hostname HOST          the Pi's hostname (default: the name, as Ra is Ra.local; only when NAME.local is already
#                            taken, e.g. annabelle-teleonome / chinampa-teleonome: annabelle.local and chinampa.local are their ESP32s)
#   --bundle DIR             organs already built: DIR/jars/*.jar, DIR/jars/Heart.jar, DIR/jars/ROOT.war,
#                            DIR/denomes/Egg.denome, optionally DIR/apache-tomcat-<v>.tar.gz
#   --build                  instead of --bundle: build every organ here from GitHub (buildorgans.sh; slow)
#   --egg FILE               the Egg (default: DIR/denomes/Egg.denome)
#   --sperm FILE             a sperm to fertilize the Egg with, after naming it; repeat for more, in order
#   --denome FILE            a Teleonome.denome already made (by the factory): no Egg, no sperms
#   --secret-file FILE       the customer's shared secret (base32, the one on every device) -> SecretKey
#   --timezone TZ            default Australia/Melbourne
#   --country CC             WiFi country, default AU
#   --second-wifi SSID       a USB WiFi dongle joins this network as well, never as the default route
#                            (e.g. a sensor board's own access point)
#   --second-wifi-password P (open network if not given)
#   --tomcat-version V       default 9.0.113 (the webapp is javax.servlet: Tomcat 9, not 10)
#   --reboot                 reboot at the end
#   --lock-down              the last step: pi gets a new random password (SSH by password allowed), and
#                            authorized_keys keeps ONLY the keys given below - the key that ran this script
#                            (e.g. the factory's provisioning key, pasted into Raspberry Pi Imager) stops working
#   --restricted-key FILE    a public key that may only run the forced command below (the factory's
#                            factory_teleonome key: it can only write devicesheart.properties)
#   --forced-command FILE    the script that key runs (set-devicesheart-settings), installed in /usr/local/bin
#   --owner-key FILE         a public key with full access (your own, for your own Pis); repeat for more
#
# With --lock-down, everything the Birth Certificate needs (pi's password, the database's password and port, the
# Pi's serial number) is written to /home/pi/birth.json (chmod 600) and to nowhere else - never to the log. The
# factory reads it, makes the Birth Certificate, and deletes it.
#
# What it does NOT do (yet): analysis.properties (the Claude key for photos), and anything that depends on the
# product beyond its sperms.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
T=/home/pi/Teleonome
LOG=/home/pi/createteleonome.log
exec > >(tee -a "$LOG") 2>&1

NAME="" HOSTNAME_WANTED="" BUNDLE="" BUILD=false EGG="" DENOME="" SECRET_FILE="" TZONE="Australia/Melbourne" COUNTRY="AU"
SECOND_SSID="" SECOND_PASS="" TOMCAT_VERSION="9.0.113" REBOOT=false
LOCK_DOWN=false RESTRICTED_KEY="" FORCED_COMMAND=""
SPERMS=() OWNER_KEYS=()

die() { echo "FAILED: $*"; exit 1; }
while [ $# -gt 0 ]; do
    case "$1" in
        --name) NAME="$2"; shift 2 ;;
        --hostname) HOSTNAME_WANTED="$2"; shift 2 ;;
        --bundle) BUNDLE="$(cd "$2" && pwd)"; shift 2 ;;
        --build) BUILD=true; shift ;;
        --egg) EGG="$2"; shift 2 ;;
        --sperm) SPERMS+=("$2"); shift 2 ;;
        --denome) DENOME="$2"; shift 2 ;;
        --secret-file) SECRET_FILE="$2"; shift 2 ;;
        --timezone) TZONE="$2"; shift 2 ;;
        --country) COUNTRY="$2"; shift 2 ;;
        --second-wifi) SECOND_SSID="$2"; shift 2 ;;
        --second-wifi-password) SECOND_PASS="$2"; shift 2 ;;
        --tomcat-version) TOMCAT_VERSION="$2"; shift 2 ;;
        --reboot) REBOOT=true; shift ;;
        --lock-down) LOCK_DOWN=true; shift ;;
        --restricted-key) RESTRICTED_KEY="$2"; shift 2 ;;
        --forced-command) FORCED_COMMAND="$2"; shift 2 ;;
        --owner-key) OWNER_KEYS+=("$2"); shift 2 ;;
        -h|--help) sed -n '2,40p' "$0"; exit 0 ;;
        *) die "unknown option $1 (--help)" ;;
    esac
done

STEPS=12
step() { echo; echo "== STEP $1/$STEPS $2 =="; }
START=$(date +%s)
echo "createteleonome.sh $(git -C "$HERE" log -1 --format='%h %ci' 2>/dev/null || echo '(not a git checkout)') on $(hostname), $(date '+%F %T')"

# ---------------------------------------------------------------------------------------------------------------
step 1 "Checks"
[ "$(id -un)" = "pi" ] || die "run this as the user pi (it uses sudo where it needs root)"
sudo -n true 2>/dev/null || die "pi needs passwordless sudo (Raspberry Pi OS has it by default)"
[[ "$NAME" =~ ^[A-Za-z][A-Za-z0-9_]{1,30}$ ]] || die "--name: starts with a letter, then letters, digits or _ (2-31 characters)"
HOSTNAME_WANTED="${HOSTNAME_WANTED:-$(echo "$NAME" | tr '_' '-')}"
[[ "$HOSTNAME_WANTED" =~ ^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$ ]] || die "--hostname: letters, digits and - (1-63 characters)"
[ "${NAME,,}" != "egg" ] || die "--name: pick a name other than Egg"
if [ -z "$BUNDLE" ] && [ "$BUILD" = false ]; then die "give --bundle DIR (organs already built) or --build"; fi
if [ -n "$BUNDLE" ]; then
    for f in TeleonomeHypothalamus Cerebellum Hippocampus Medula Heart; do
        [ -f "$BUNDLE/jars/$f.jar" ] || die "$BUNDLE/jars/$f.jar is missing"
    done
    [ -f "$BUNDLE/jars/ROOT.war" ] || die "$BUNDLE/jars/ROOT.war is missing"
fi
if [ -z "$DENOME" ]; then
    [ -n "$EGG" ] || EGG="${BUNDLE:+$BUNDLE/denomes/Egg.denome}"
    [ -n "$EGG" ] && [ -f "$EGG" ] || die "no Egg: give --egg FILE (or --denome FILE)"
    for s in "${SPERMS[@]}"; do [ -f "$s" ] || die "sperm $s not found"; done
else
    [ -f "$DENOME" ] || die "--denome $DENOME not found"
fi
[ -z "$SECRET_FILE" ] || [ -f "$SECRET_FILE" ] || die "--secret-file $SECRET_FILE not found"
if [ -n "$RESTRICTED_KEY" ]; then
    [ -f "$RESTRICTED_KEY" ] || die "--restricted-key $RESTRICTED_KEY not found"
    [ -n "$FORCED_COMMAND" ] && [ -f "$FORCED_COMMAND" ] || die "--restricted-key needs --forced-command FILE"
fi
for k in "${OWNER_KEYS[@]}"; do [ -f "$k" ] || die "--owner-key $k not found"; done
if [ "$LOCK_DOWN" = true ] && [ -z "$RESTRICTED_KEY" ] && [ ${#OWNER_KEYS[@]} -eq 0 ]; then
    echo "note: --lock-down with no key: after this, the Pi is reached only with pi's new password"
fi
for f in scripts/startteleonome.sh scripts/teleonome.service sql/teleonome-schema.sql config/Log4J.properties Genesis.java; do
    [ -f "$HERE/$f" ] || die "$HERE/$f is missing: run this from its folder in the organbuilder repository"
done
grep -q -i -E 'trixie|bookworm' /etc/os-release || echo "warning: not Raspberry Pi OS Trixie/Bookworm - carrying on"
echo "Creating $NAME ($(uname -m), $(grep PRETTY_NAME /etc/os-release | cut -d= -f2))"

# ---------------------------------------------------------------------------------------------------------------
step 2 "Packages"
# git and maven always (2026-12-21): every Teleonome can rebuild its own organs from GitHub with buildorgans.sh /
# buildorgan.sh, also one made from the factory's bundle (chinampa-teleonome had neither). avahi-utils (2026-12-21):
# avahi-browse, which ModuleDiscovery uses to find the DigitalStables modules on the network (_digitalstables._tcp)
PKGS="default-jdk-headless postgresql curl ca-certificates unzip openssl avahi-daemon avahi-utils iw rfkill cron git maven"
sudo apt-get update -q
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q $PKGS
java -version 2>&1 | head -1
JAVA_MAJOR=$(java -version 2>&1 | sed -n 's/.*version "\([0-9]*\).*/\1/p' | head -1)
[ "${JAVA_MAJOR:-0}" -ge 11 ] || die "Java 11 or newer is needed (found ${JAVA_MAJOR:-none})"

# ---------------------------------------------------------------------------------------------------------------
step 3 "Name, time zone, country, groups"
if [ "$(hostname)" != "$HOSTNAME_WANTED" ]; then
    # /etc/hosts first, keeping the old name too: renamed first, every sudo after it said "unable to resolve host"
    # until /etc/hosts caught up (2026-12-19, Chinampa's clean run)
    OLD_HOSTNAME="$(hostname)"
    if grep -q '^127\.0\.1\.1' /etc/hosts; then
        sudo sed -i "s/^127\.0\.1\.1.*/127.0.1.1\t$HOSTNAME_WANTED $OLD_HOSTNAME/" /etc/hosts
    else
        echo -e "127.0.1.1\t$HOSTNAME_WANTED $OLD_HOSTNAME" | sudo tee -a /etc/hosts >/dev/null
    fi
    sudo hostnamectl set-hostname "$HOSTNAME_WANTED"
    sudo sed -i "s/^127\.0\.1\.1.*/127.0.1.1\t$HOSTNAME_WANTED/" /etc/hosts
fi
sudo timedatectl set-timezone "$TZONE"
if command -v raspi-config >/dev/null; then sudo raspi-config nonint do_wifi_country "$COUNTRY" || true; fi
for g in dialout gpio i2c spi; do getent group $g >/dev/null && sudo usermod -a -G $g pi; done
sudo systemctl enable --now ssh >/dev/null 2>&1 || true
echo "Teleonome $NAME, hostname $HOSTNAME_WANTED ($HOSTNAME_WANTED.local), time zone $TZONE, WiFi country $COUNTRY"

# ---------------------------------------------------------------------------------------------------------------
step 4 "Folders"
mkdir -p $T/{lib,logs,cronlogs,pulses,tmp,avocado,build,heart/config,heart/logs}
cd $T

# ---------------------------------------------------------------------------------------------------------------
step 5 "Database"
PGPORT=$(pg_lsclusters -h | awk '$4=="online"{print $3; exit}')
[ -n "$PGPORT" ] || { sudo systemctl start postgresql; PGPORT=$(pg_lsclusters -h | awk '{print $3; exit}'); }
[ -n "$PGPORT" ] || die "no PostgreSQL cluster"
# keep the password of an earlier run, so the database and app.properties stay in step
PGPWD=""
[ -f lib/app.properties ] && PGPWD=$(sed -n 's/^pwd=//p' lib/app.properties | head -1)
[ -n "$PGPWD" ] || PGPWD=$(openssl rand -hex 16)
sudo -u postgres psql -q -p "$PGPORT" -c "ALTER USER postgres PASSWORD '$PGPWD';" >/dev/null
if ! sudo -u postgres psql -p "$PGPORT" -lqt | cut -d'|' -f1 | grep -qw teleonome; then
    sudo -u postgres createdb -p "$PGPORT" teleonome
    echo "made the database teleonome"
fi
if [ "$(sudo -u postgres psql -p "$PGPORT" -d teleonome -tAc "select count(*) from information_schema.tables where table_name='pulse'")" = "0" ]; then
    sudo -u postgres psql -q -p "$PGPORT" -d teleonome -v ON_ERROR_STOP=1 -f - < "$HERE/sql/teleonome-schema.sql" >/dev/null
    echo "loaded the schema"
fi
# app.properties: what every organ reads (port, pwd; heartPort=/factoryUrl= only where they differ)
touch lib/app.properties
chmod 600 lib/app.properties
grep -v -E '^(port|pwd)=' lib/app.properties > lib/app.properties.new || true
{ echo "port=$PGPORT"; echo "pwd=$PGPWD"; cat lib/app.properties.new; } > lib/app.properties
rm -f lib/app.properties.new
echo "PostgreSQL $(psql --version | awk '{print $3}') on port $PGPORT, password in lib/app.properties"

# ---------------------------------------------------------------------------------------------------------------
step 6 "Web server (Tomcat $TOMCAT_VERSION)"
if [ ! -x $T/tomcat/bin/catalina.sh ]; then
    TGZ="apache-tomcat-$TOMCAT_VERSION.tar.gz"
    if [ -n "$BUNDLE" ] && [ -f "$BUNDLE/$TGZ" ]; then
        cp "$BUNDLE/$TGZ" /tmp/$TGZ
    else
        URL="https://archive.apache.org/dist/tomcat/tomcat-9/v$TOMCAT_VERSION/bin/$TGZ"
        curl -fsSL -o /tmp/$TGZ "$URL"
        curl -fsSL -o /tmp/$TGZ.sha512 "$URL.sha512"
        (cd /tmp && echo "$(awk '{print $1}' $TGZ.sha512)  $TGZ" | sha512sum -c -) || die "Tomcat download failed its checksum"
    fi
    rm -rf $T/tomcat.new && mkdir -p $T/tomcat.new
    tar xzf /tmp/$TGZ -C $T/tomcat.new --strip-components=1
    rm -rf $T/tomcat.new/webapps/{ROOT,docs,examples,host-manager,manager}
    mv $T/tomcat.new $T/tomcat
    rm -f /tmp/$TGZ /tmp/$TGZ.sha512
fi
# port 80 (the organs and the web server run as root, as on AnnabelleTeleonome)
sed -i 's/port="8080"/port="80"/' $T/tomcat/conf/server.xml
echo "Tomcat in $T/tomcat, port 80"

# ---------------------------------------------------------------------------------------------------------------
step 7 "Organs"
if [ -n "$BUNDLE" ]; then
    for j in "$BUNDLE"/jars/*.jar; do
        case "$(basename "$j")" in
            Heart.jar) cp "$j" $T/heart/Heart.jar ;;
            *) cp "$j" $T/ ;;
        esac
    done
    rm -rf $T/tomcat/webapps/ROOT
    cp "$BUNDLE/jars/ROOT.war" $T/tomcat/webapps/ROOT.war
else
    cp "$HERE/buildorgans.sh" "$HERE/buildorgan.sh" $T/
    chmod +x $T/buildorgans.sh $T/buildorgan.sh
    $T/buildorgans.sh
fi
ls -la $T/*.jar $T/heart/Heart.jar $T/tomcat/webapps/ROOT.war

# ---------------------------------------------------------------------------------------------------------------
step 8 "Configuration"
cp "$HERE/config/Log4J.properties" "$HERE/config/hippocampus.properties" $T/lib/
cp "$HERE/config/moquette.conf" "$HERE/config/moquette-log.properties" "$HERE/config/password_file.conf" $T/heart/config/
cp "$HERE"/scripts/Start*.sh $T/
mv -f $T/StartHeartBG.sh $T/heart/StartHeartBG.sh
cp "$HERE/scripts/startteleonome.sh" $T/
chmod +x $T/*.sh $T/heart/*.sh
if [ -n "$SECRET_FILE" ]; then
    tr -d ' \r\n' < "$SECRET_FILE" > $T/SecretKey
    chmod 600 $T/SecretKey
    echo "SecretKey written (the customer's secret; the mother, SimpleMicroController, reads it)"
elif [ ! -f $T/SecretKey ]; then
    echo "warning: no --secret-file and no SecretKey: field packets and commands cannot be checked until one is put in $T/SecretKey"
fi
cp "$HERE/buildorgans.sh" "$HERE/buildorgan.sh" $T/ && chmod +x $T/buildorgans.sh $T/buildorgan.sh

# ---------------------------------------------------------------------------------------------------------------
step 9 "Denome"
if [ -f $T/Teleonome.denome ] && [ "$(python3 -c "import json,sys;print(json.load(open('$T/Teleonome.denome'))['Denome']['Name'])" 2>/dev/null)" = "$NAME" ] && [ -z "$DENOME" ]; then
    echo "Teleonome.denome is already $NAME: kept (fertilize later sperms with the Fertilizer)"
elif [ -n "$DENOME" ]; then
    cp "$DENOME" $T/Teleonome.denome
    echo "Teleonome.denome from $DENOME"
else
    cp "$EGG" $T/avocado/Egg.denome
    for s in "${SPERMS[@]}"; do cp "$s" $T/avocado/; done
    # Genesis.java runs as it is (no build), with the framework inside TeleonomeHypothalamus.jar
    java -cp $T/TeleonomeHypothalamus.jar "$HERE/Genesis.java" "$EGG" "$NAME" $T/Teleonome.denome.new "${SPERMS[@]}"
    mv $T/Teleonome.denome.new $T/Teleonome.denome
fi
cp $T/Teleonome.denome $T/Teleonome.original
# InitOperationalMode: the Hypothalamus reads it at start and its PulseThread compares it with the Denome's identity;
# without it the first pulse dies with a NullPointerException (Chinampa, 2026-12-20). No newline: compared with equals().
if [ ! -f $T/InitOperationalMode ]; then
    printf 'Organism' > $T/InitOperationalMode
    echo "InitOperationalMode written (Organism)"
fi

# ---------------------------------------------------------------------------------------------------------------
step 10 "Start at boot"
sudo cp "$HERE/scripts/teleonome.service" /etc/systemd/system/teleonome.service
sudo systemctl daemon-reload
sudo systemctl enable teleonome.service
# Medula, the watchdog, every 5 minutes (once). 2026-12-19: '|| true' - a fresh Pi has no crontab, so crontab -l
# fails and grep -v finds nothing; under set -e/pipefail that ended the script here (Chinampa's first run)
{ crontab -l 2>/dev/null | grep -v 'StartMedula.sh' || true; echo "*/5 * * * * $T/StartMedula.sh >> $T/cronlogs/medula.log 2>&1"; } | crontab -
echo "teleonome.service enabled; Medula in pi's crontab"

# ---------------------------------------------------------------------------------------------------------------
step 11 "Second WiFi"
if [ -n "$SECOND_SSID" ]; then
    command -v nmcli >/dev/null || die "NetworkManager (nmcli) is needed for --second-wifi"
    sudo rfkill unblock wifi || true
    # the dongle = any wireless interface that is not the Pi's own (brcmfmac); bound by its MAC, so it does not
    # matter whether it comes up as wlan0 or wlan1
    DONGLE=""
    for i in /sys/class/net/*; do
        [ -d "$i/wireless" ] || continue
        drv=$(basename "$(readlink -f "$i/device/driver")" 2>/dev/null || true)
        [ "$drv" = "brcmfmac" ] && continue
        DONGLE=$(basename "$i")
    done
    [ -n "$DONGLE" ] || die "no USB WiFi dongle found (plug it in and run again)"
    MAC=$(cat /sys/class/net/$DONGLE/address)
    sudo nmcli connection delete teleonome-second >/dev/null 2>&1 || true
    if [ -n "$SECOND_PASS" ]; then
        sudo nmcli connection add type wifi con-name teleonome-second ssid "$SECOND_SSID" 802-11-wireless.mac-address "$MAC" \
            wifi-sec.key-mgmt wpa-psk wifi-sec.psk "$SECOND_PASS" ipv4.method auto ipv4.never-default yes ipv6.method ignore connection.autoconnect yes >/dev/null
    else
        sudo nmcli connection add type wifi con-name teleonome-second ssid "$SECOND_SSID" 802-11-wireless.mac-address "$MAC" \
            ipv4.method auto ipv4.never-default yes ipv6.method ignore connection.autoconnect yes >/dev/null
    fi
    sudo nmcli connection up teleonome-second >/dev/null 2>&1 || echo "warning: could not join $SECOND_SSID now (out of range?) - it will keep trying"
    echo "dongle $DONGLE ($MAC) joins $SECOND_SSID, never the default route"
else
    echo "no second WiFi asked for"
fi

# ---------------------------------------------------------------------------------------------------------------
step 12 "Access"
if [ "$LOCK_DOWN" = true ]; then
    # the restricted key's forced command
    if [ -n "$RESTRICTED_KEY" ]; then
        sudo install -o root -g root -m 755 "$FORCED_COMMAND" /usr/local/bin/$(basename "$FORCED_COMMAND")
    fi
    # authorized_keys: only what was given. The session running this script stays open; new ones need these keys.
    AK=/home/pi/.ssh/authorized_keys
    mkdir -p /home/pi/.ssh && chmod 700 /home/pi/.ssh
    {
        if [ -n "$RESTRICTED_KEY" ]; then
            echo "command=\"/usr/local/bin/$(basename "$FORCED_COMMAND")\",restrict $(head -1 "$RESTRICTED_KEY")"
        fi
        for k in "${OWNER_KEYS[@]}"; do head -1 "$k"; done
    } > $AK.new
    chmod 600 $AK.new && mv -f $AK.new $AK
    # pi's own password (on the Birth Certificate), and SSH by password, which Imager turns off with a key
    # 20 characters with no look-alikes (0 O 1 l I): it is typed from the printed Birth Certificate
    PIPWD=$(python3 -c "import secrets; a='ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789'; print(''.join(secrets.choice(a) for _ in range(20)))")
    echo "pi:$PIPWD" | sudo chpasswd
    echo "PasswordAuthentication yes" | sudo tee /etc/ssh/sshd_config.d/10-teleonome.conf >/dev/null
    sudo systemctl reload ssh 2>/dev/null || sudo systemctl reload sshd 2>/dev/null || true
    # everything the Birth Certificate needs, for the factory to collect - never echoed
    PISERIAL=$(tr -d '\0' 2>/dev/null < /proc/device-tree/serial-number || awk '/^Serial/{print $3}' /proc/cpuinfo)
    (umask 077; python3 - "$NAME" "$PISERIAL" "$PIPWD" "$PGPWD" "$PGPORT" > /home/pi/birth.json <<'PYEOF'
import json, sys, socket, datetime
n, serial, pipwd, pgpwd, pgport = sys.argv[1:6]
print(json.dumps({"teleonomeName": n, "hostname": socket.gethostname(), "piSerialNumber": serial,
                  "piUserPassword": pipwd, "postgresqlPassword": pgpwd, "postgresqlPort": int(pgport),
                  "createdOn": datetime.datetime.now().astimezone().isoformat(timespec="seconds")}))
PYEOF
    )
    unset PIPWD
    echo "authorized_keys: $([ -n "$RESTRICTED_KEY" ] && echo "the restricted key (only $(basename "$FORCED_COMMAND"))") ${#OWNER_KEYS[@]} owner key(s); the key that ran this no longer works"
    echo "pi has a new password: it is in /home/pi/birth.json for the Birth Certificate"
else
    echo "access left as it was (no --lock-down)"
fi

# ---------------------------------------------------------------------------------------------------------------
echo
echo "== DONE =="
echo "$NAME was created in $(( $(date +%s) - START )) s. Log: $LOG"
echo "Web page: http://$HOSTNAME_WANTED.local/   Organs start at boot (teleonome.service), Medula keeps them running."
if [ "$REBOOT" = true ]; then
    echo "rebooting"
    sudo reboot
else
    echo "Reboot to start it: sudo reboot   (or now: sudo systemctl start teleonome)"
fi
