#!/system/bin/sh
ui_print "- Installing feka Wi-Fi & Performance (munch)..."

# Clean up legacy split tweaks if present
if [ -d /data/adb/modules/feka-wifi-perf ]; then
    ui_print "- Removing legacy feka-wifi-perf module..."
    rm -rf /data/adb/modules/feka-wifi-perf
fi
if [ -f /data/adb/service.d/feka-gaming-boost.sh ]; then
    ui_print "- Removing legacy feka-gaming-boost.sh..."
    rm -f /data/adb/service.d/feka-gaming-boost.sh
fi

set_perm_recursive "$MODPATH" 0 0 0755 0644
set_perm "$MODPATH/post-fs-data.sh" 0 0 0755
set_perm "$MODPATH/service.sh" 0 0 0755
set_perm "$MODPATH/uninstall.sh" 0 0 0755
chcon u:object_r:vendor_configs_file:s0 "$MODPATH/system/vendor/etc/wifi/WCNSS_qcom_cfg.ini" 2>/dev/null || true
ui_print "- Done!"
