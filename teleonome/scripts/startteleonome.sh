#!/bin/sh
# Starts a Teleonome's organs in order, the same sequence as AnnabelleTeleonome's /etc/rc.local (2026-12-18).
# Run once at boot by teleonome.service (root). Medula (cron, every 5 minutes) is the watchdog that restarts an organ
# that died, through the same Start*BG.sh scripts - so these are started here and not as systemd services of their own,
# or two watchdogs would fight over them.
T=/home/pi/Teleonome
echo "$(date '+%F %T') starting the Teleonome"

echo "starting the heart"
cd $T/heart && sh StartHeartBG.sh
sleep 30

echo "starting the hippocampus"
cd $T && sh StartHippocampusBG.sh

echo "starting the cerebellum"
cd $T && sh StartCerebellumBG.sh

echo "starting the web server"
cd $T && sh StartWebserverBG.sh
sleep 25

echo "starting the hypothalamus"
cd $T && sh StartHypothalamusBG.sh
exit 0
