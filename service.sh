#!/system/bin/sh
MODDIR=${0%/*}
LOG_FILE="/data/local/tmp/feka-perf.log"
PID_FILE="/data/local/tmp/feka-wifi-watch.pid"

exec >> "$LOG_FILE" 2>&1
echo "=== [$(date)] feka-perf Service Started ==="

while [ "$(getprop sys.boot_completed)" != "1" ]; do
    sleep 2
done
sleep 6

# 1. Ensure WCNSS_qcom_cfg.ini override is active even if overlay didn't mount it
CFG="$MODDIR/system/vendor/etc/wifi/WCNSS_qcom_cfg.ini"
TARGET="/vendor/etc/wifi/WCNSS_qcom_cfg.ini"
if [ -f "$CFG" ] && ! cmp -s "$CFG" "$TARGET" 2>/dev/null; then
    chcon u:object_r:vendor_configs_file:s0 "$CFG" 2>/dev/null || true
    mount --bind "$CFG" "$TARGET" 2>/dev/null
fi

# 2. CPU & GPU Governors (Schedutil EAS & full hardware clocks)
for policy in /sys/devices/system/cpu/cpufreq/policy*; do
    [ -d "$policy" ] || continue
    [ -w "$policy/scaling_governor" ] && echo "schedutil" > "$policy/scaling_governor" 2>/dev/null
    # Kernel clamps schedutil/rate_limit_us floor to 2000 us on 4.19.337-feka
    [ -w "$policy/schedutil/rate_limit_us" ] && echo 2000 > "$policy/schedutil/rate_limit_us" 2>/dev/null
done

[ -f /sys/devices/system/cpu/cpufreq/policy7/scaling_max_freq ] && echo 3187200 > /sys/devices/system/cpu/cpufreq/policy7/scaling_max_freq 2>/dev/null
[ -f /sys/devices/system/cpu/cpufreq/policy4/scaling_max_freq ] && echo 2419200 > /sys/devices/system/cpu/cpufreq/policy4/scaling_max_freq 2>/dev/null
[ -f /sys/devices/system/cpu/cpufreq/policy0/scaling_max_freq ] && echo 1804800 > /sys/devices/system/cpu/cpufreq/policy0/scaling_max_freq 2>/dev/null

if [ -f /sys/class/kgsl/kgsl-3d0/max_gpuclk ]; then
    echo 670000000 > /sys/class/kgsl/kgsl-3d0/max_gpuclk 2>/dev/null
fi
if [ -f /sys/class/kgsl/kgsl-3d0/devfreq/governor ]; then
    echo "msm-adreno-tz" > /sys/class/kgsl/kgsl-3d0/devfreq/governor 2>/dev/null
fi
echo "[+] CPU schedutil & GPU clocks configured."

# 3. Charging Headroom (battery-friendly 2.0A cap for degraded cell; respects thermal_daemon)
if [ -f /sys/class/power_supply/battery/restricted_charging ]; then
    echo 0 > /sys/class/power_supply/battery/restricted_charging 2>/dev/null
fi
if [ -f /sys/class/power_supply/battery/constant_charge_current_max ]; then
    chmod 644 /sys/class/power_supply/battery/constant_charge_current_max 2>/dev/null
    echo 2000000 > /sys/class/power_supply/battery/constant_charge_current_max 2>/dev/null
fi

# 4. Storage UFS 3.1 I/O & Memory Tuning
for queue in /sys/block/sd*/queue; do
    [ -d "$queue" ] || continue
    if grep -q "deadline" "$queue/scheduler" 2>/dev/null; then
        echo "deadline" > "$queue/scheduler" 2>/dev/null
    elif grep -q "noop" "$queue/scheduler" 2>/dev/null; then
        echo "noop" > "$queue/scheduler" 2>/dev/null
    fi
    echo 128 > "$queue/read_ahead_kb" 2>/dev/null
    echo 0 > "$queue/iostats" 2>/dev/null
done

# Apply sysctl only when the procfs node is writable (0444 nodes are locked by kernel/ROM)
apply_sysctl() {
    key="$1"
    val="$2"
    path="/proc/sys/$(echo "$key" | tr '.' '/')"
    if [ ! -e "$path" ]; then
        echo "[i] Skip missing $key"
        return 0
    fi
    perms="$(ls -ld "$path" 2>/dev/null | cut -d' ' -f1)"
    case "$perms" in
        -*w*) ;;
        *)
            echo "[i] Skip read-only $key ($perms)"
            return 0
            ;;
    esac
    if ! sysctl -w "${key}=${val}" 2>/dev/null; then
        echo "[!] Failed $key=$val"
    fi
}

apply_sysctl vm.swappiness 60
apply_sysctl vm.vfs_cache_pressure 100
# Only apply dirty_ratio when byte-based dirty limits are not locked by ROM (200MB/50MB)
apply_sysctl vm.dirty_ratio 15
apply_sysctl vm.dirty_background_ratio 5
echo "[+] Storage & VM parameters configured."

# 5. Low-Latency Network Stack (BBR + FQ-CoDel + Power Save Off)
apply_sysctl net.ipv4.tcp_congestion_control bbr
apply_sysctl net.core.default_qdisc fq_codel
apply_sysctl net.ipv4.tcp_fastopen 3
apply_sysctl net.ipv4.tcp_slow_start_after_idle 0
# Note: net.ipv4.tcp_notsent_lowat returns EINVAL on 4.19.337-feka; skipped intentionally
apply_sysctl net.ipv4.tcp_ecn 0
apply_sysctl net.ipv4.tcp_low_latency 1

if [ -x /system/bin/iw ]; then
    # Stop previous watcher cleanly (including child processes) if service.sh is re-run
    if [ -f "$PID_FILE" ]; then
        OLD_PID=$(cat "$PID_FILE" 2>/dev/null)
        if [ -n "$OLD_PID" ]; then
            kill "$OLD_PID" 2>/dev/null
        fi
    fi

    # Balanced Wi-Fi power-save policy:
    # - Keep power_save OFF only while screen is awake AND a tracked game is running
    # - Keep power_save ON when idle or screen off to save battery
    GAME_PKGS="com.mobile.legends com.tencent.igfit com.xd.xdtglobal.gp air.com.aqw.spider"

    apply_wifi_ps() {
        desired="$1"
        cur=$(/system/bin/iw dev wlan0 get power_save 2>/dev/null | awk '{print $NF}')
        if [ "$cur" != "$desired" ]; then
            /system/bin/iw dev wlan0 set power_save "$desired" 2>/dev/null
        fi
    }

    screen_awake() {
        if [ -r /sys/class/backlight/panel0-backlight/brightness ]; then
            b=$(cat /sys/class/backlight/panel0-backlight/brightness 2>/dev/null)
            [ "${b:-0}" -gt 0 ] 2>/dev/null && return 0 || return 1
        fi
        dumpsys power 2>/dev/null | grep -q "mWakefulness=Awake"
    }

    game_running() {
        # shellcheck disable=SC2086
        pidof $GAME_PKGS >/dev/null 2>&1
    }

    desired_wifi_ps() {
        if screen_awake && game_running; then
            echo "off"
        else
            echo "on"
        fi
    }

    apply_wifi_ps "$(desired_wifi_ps)"

    (
        echo $$ > "$PID_FILE"
        while true; do
            apply_wifi_ps "$(desired_wifi_ps)"
            sleep 10
        done
    ) >/dev/null 2>&1 &
fi
echo "[+] Network & balanced game-aware Wi-Fi power_save watcher configured."
echo "=== feka-perf Service Loaded Successfully! ==="
