#!/bin/sh
# where this laptop's sensors are, one line each: temp, throttled, fan… . No battery = no laptop = no line. S = another /sys, for tests
S="${S:-/sys}"
ls "$S"/class/power_supply/BAT* >/dev/null 2>&1 || exit 0
for z in "$S"/class/thermal/thermal_zone*; do [ "$(cat "$z/type" 2>/dev/null)" = x86_pkg_temp ] && t="$z/temp"; done
[ -n "$t" ] || for h in "$S"/class/hwmon/hwmon*; do case "$(cat "$h/name" 2>/dev/null)" in coretemp|k10temp) t="$h/temp1_input" ;; esac; done
[ -n "$t" ] || exit 0
echo "temp $t"
f="$S/devices/system/cpu/cpu0/thermal_throttle/package_throttle_count"; [ -r "$f" ] && echo "throttled $f"
for f in "$S"/class/hwmon/hwmon*/fan*_input; do [ -r "$f" ] && echo "fan $f"; done
exit 0
