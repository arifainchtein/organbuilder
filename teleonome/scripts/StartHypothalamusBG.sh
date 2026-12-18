#rm /dev/ttyUSB0
#ln -s /dev/ttyACM0 /dev/ttyUSB0
(
exec >/dev/null 2>&1
sudo env MALLOC_ARENA_MAX=1 java -Djava.ext.dirs -Xss256k -Djava.library.path=/usr/lib/jni -XX:+HeapDumpOnOutOfMemoryError -Xms96m  -Xmx384m -XX:MaxMetaspaceSize=192m -XX:MaxDirectMemorySize=32m -XX:+ExitOnOutOfMemoryError   -Xloggc:/home/pi/Teleonome/logs/gc.log -XX:CompileCommand=exclude,com/teleonome/framework/denome/DenomeManager.initializePulse -jar TeleonomeHypothalamus.jar > /home/pi/Teleonome/logs/HypothalamusStdout.log 2>&1
EXIT_CODE=$?
SIGNAL=""
if [ "$EXIT_CODE" -gt 128 ]; then
  SIGNAL=$((EXIT_CODE - 128))
fi
echo "$(date '+%Y-%m-%d %H:%M:%S') Hypothalamus process exited, exit_code=$EXIT_CODE signal=$SIGNAL" >> /home/pi/Teleonome/logs/HypothalamusDeath.log
) &
