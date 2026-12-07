#!/system/bin/sh
# Remove stale wpa_supplicant sockets left by unclean reboots before wpa_supplicant starts
rm -f /data/vendor/wifi/wpa/sockets/wlan0 /data/vendor/wifi/wpa/sockets/p2p0 2>/dev/null
