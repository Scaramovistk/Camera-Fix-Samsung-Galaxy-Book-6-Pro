#!/bin/sh
# Read-only health check of every layer of the camera stack.
ok(){ printf '  [OK]   %s\n' "$1"; }; bad(){ printf '  [FAIL] %s\n' "$1"; }
echo "1. Kernel / ACPI"
grep -q 'acpi_osi=Windows 2022\|acpi_osi="Windows 2022"' /proc/cmdline && ok "acpi_osi=\"Windows 2022\" active" || bad "acpi_osi not on kernel cmdline"
[ -e /sys/bus/acpi/devices/SSLC2000:00 ] && ok "ACPI sensor SSLC2000:00 present" || bad "SSLC2000:00 missing (ACPI mode)"
echo "2. Drivers"
for m in intel_ipu7 intel_ipu7_isys ipu_bridge sc200pc; do lsmod | grep -q "^$m " && ok "module $m loaded" || bad "module $m not loaded"; done
dkms status 2>/dev/null | grep -E 'sc200pc|ipu-bridge-sslc2000|ipu7' | sed 's/^/         /'
journalctl -k -b --no-pager 2>/dev/null | grep -q 'detected SC200PC' && ok "sensor detected on I2C" || bad "sensor not detected in kernel log"
echo "3. Permissions"
id -nG | grep -qw video && ok "user in 'video' group" || bad "user not in 'video' group"
[ "$(stat -c %G /dev/dma_heap/system 2>/dev/null)" = video ] && ok "/dev/dma_heap/system group video" || bad "dma_heap rule missing"
echo "4. libcamera"
cam --list 2>/dev/null | grep -q 'Internal front camera' && ok "cam --list sees the camera" || bad "libcamera does not list the camera (or it is busy)"
echo "5. PipeWire / WirePlumber"
journalctl --user -u wireplumber -b --no-pager 2>/dev/null | grep 'Using tuning' | tail -1 | sed 's/.*Using/         Using/'
wpctl status 2>/dev/null | grep -q 'Built-in Front Camera' && ok "PipeWire source 'Built-in Front Camera'" || bad "no PipeWire camera source"
