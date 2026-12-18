(
exec >/dev/null 2>&1
sudo java   -Xms120m  -Xmx240m -XX:MaxMetaspaceSize=64m -XX:MaxDirectMemorySize=16m -Xss256k -XX:+ExitOnOutOfMemoryError  -jar Cerebellum.jar > /home/pi/Teleonome/logs/CerebellumStdout.log 2>&1
EXIT_CODE=$?
SIGNAL=""
if [ "$EXIT_CODE" -gt 128 ]; then
  SIGNAL=$((EXIT_CODE - 128))
fi
echo "$(date '+%Y-%m-%d %H:%M:%S') Cerebellum process exited, exit_code=$EXIT_CODE signal=$SIGNAL" >> /home/pi/Teleonome/logs/CerebellumDeath.log
) &
