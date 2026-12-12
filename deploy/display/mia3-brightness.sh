#!/bin/sh
# Set the Mi A3 AMOLED panel to 50 % brightness for the local status display.
set -eu
b=/sys/class/backlight/5e94000.dsi.0
[ -r "$b/max_brightness" ] || exit 0
max=$(cat "$b/max_brightness")
[ "$max" -gt 0 ] 2>/dev/null || exit 0
echo $((max / 2)) > "$b/brightness"
