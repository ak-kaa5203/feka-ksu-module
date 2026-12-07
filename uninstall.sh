#!/system/bin/sh
PID_FILE="/data/local/tmp/feka-wifi-watch.pid"
if [ -f "$PID_FILE" ]; then
    kill "$(cat "$PID_FILE" 2>/dev/null)" 2>/dev/null
    rm -f "$PID_FILE"
fi
rm -f /data/local/tmp/feka-perf.log /data/local/tmp/feka-gaming.log
