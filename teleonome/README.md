# Making a Teleonome

`createteleonome.sh` turns a freshly imaged Raspberry Pi (Raspberry Pi OS Lite 64-bit, user `pi`, SSH on) into a
Teleonome. It asks nothing, so the factory can run it and show its `== STEP n/11 ==` lines as progress. Running it a
second time is safe.

```
git clone https://github.com/arifainchtein/organbuilder.git
cd organbuilder/teleonome
./createteleonome.sh --name MyGreenhouse --bundle ~/bundle --sperm ~/bundle/sperms/MyGreenhouse.sperm \
                     --secret-file ~/bundle/SecretKey --second-wifi MySensorsWiFi --reboot
```

To make your own Teleonome, leave out `--sperm` (you get a named Egg) or write your own sperm: the Egg and the
general sperms are in the public [avocado](https://github.com/arifainchtein/avocado) repository.

## The bundle (organs already built: nothing to compile on the Pi)

```
bundle/
  jars/TeleonomeHypothalamus.jar Cerebellum.jar Hippocampus.jar Medula.jar Thalamus.jar
       Sertoli.jar Fertilizer.jar SerialTalker.jar BirthCertificateCreator.jar Heart.jar ROOT.war
  denomes/Egg.denome            (from the avocado repository)
  sperms/<Product>.sperm        (your own Teleonome's sperm; DigitalStables' products, like Chinampa, come
                                 from the factory and are not in any public repository)
  apache-tomcat-9.0.113.tar.gz  (optional: otherwise downloaded from archive.apache.org and checked)
  SecretKey                     (the customer's secret; never in a repository)
```

Hippocrates is not part of a Teleonome.

## Building instead

`--build` in place of `--bundle` runs `buildorgans.sh`, which clones every organ from its public GitHub repository
into `/home/pi/Teleonome/build` and builds them all with this repository's `pom.xml`. `buildorgans.sh framework
TeleonomeHypothalamus` rebuilds only those (framework first, whatever the order), and `buildorgan.sh <repo>` one organ;
both scripts are in `/home/pi/Teleonome` on every Teleonome, with git and maven, bundle or not. Nobody needs a
password: the repositories are public.

## What is here

| File | What |
|---|---|
| `createteleonome.sh` | makes the Teleonome |
| `buildorgans.sh`, `buildorgan.sh` | build every organ, or one, from GitHub |
| `Genesis.java` | names the Egg and fertilizes it with sperms (framework `Birth` + `FertilizerEngine`), run by Java as source with no build |
| `sql/teleonome-schema.sql` | the database schema (from AnnabelleTeleonome, no data) |
| `config/` | Log4J, hippocampus and the heart's moquette configuration |
| `scripts/Start*.sh` | how each organ is started (as on AnnabelleTeleonome) |
| `scripts/startteleonome.sh`, `teleonome.service` | start the organs at boot, in order; Medula (cron) keeps them running |
