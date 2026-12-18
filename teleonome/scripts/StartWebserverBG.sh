echo done java home
export PATH=$PATH:$JAVA_HOME/bin
export TOMCAT_HOME=/home/pi/Teleonome/tomcat
export JAVA_OPTS=" -Xms120m -Xmx240m -XX:MaxMetaspaceSize=128m -XX:MaxDirectMemorySize=32m -Xss512k -XX:+ExitOnOutOfMemoryError -Djava.library.path=/usr/lib/jni   -XX:+HeapDumpOnOutOfMemoryError   -Xloggc:/home/pi/Teleonome/logs/webgc.log "

echo tomcat home before calling catalina is $TOMCAT_HOME
echo java home before calling catalina is $JAVA_HOME
echo CLASSPATH before calling catalina is $CLASSPATH

sh tomcat/bin/catalina.sh run > /dev/null 2>&1 &
