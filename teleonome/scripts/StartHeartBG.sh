cd /home/pi/Teleonome/heart
sudo java  -Djava.library.path=/usr/lib/jni -XX:+HeapDumpOnOutOfMemoryError -Xms120m  -Xmx250m -XX:MaxMetaspaceSize=64m -XX:MaxDirectMemorySize=16m -Xss256k -XX:+ExitOnOutOfMemoryError     -jar /home/pi/Teleonome/heart/Heart.jar > /dev/null 2>&1 &
