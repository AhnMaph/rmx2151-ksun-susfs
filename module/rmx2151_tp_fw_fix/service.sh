#!/system/bin/sh
# post-fs-data has already overlaid the firmware; reload right away (late_start, before the lock
# screen) instead of waiting for boot_completed, so touch works for unlocking after a reboot.
# The reload goes into the touch chip's RAM only, never its flash.
for i in $(seq 1 30); do [ -e /proc/touchpanel/tp_fw_update ] && break; sleep 1; done
[ -e /proc/touchpanel/tp_fw_update ] && echo 1 > /proc/touchpanel/tp_fw_update
