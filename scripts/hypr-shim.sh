# hypr-shim: the session runs `start-hyprland --path <this>`. After a crash start-hyprland restarts
# Hyprland with --safe-mode = compiled-in example config (no binds, no bar → tty). Here instead:
#   crash 1–2 within 2 min → real config again; loader (hypr/init.lua) toasts crash-note
#   crash 3–4              → rescue.lua: terminal, launcher, log out
#   crash 5+               → stock safe mode
# $REAL = Hyprland binary, $RESCUE = rescue.lua (both set by the nix wrapper). Keep dull: this is the login path.
state="${XDG_STATE_HOME:-$HOME/.local/state}/yotland"
args=()
safe=0
for a in "$@"; do
  if [ "$a" = --safe-mode ]; then safe=1; else args+=("$a"); fi
done
if [ "$safe" = 0 ]; then
  rm -f "${XDG_RUNTIME_DIR:-/tmp}/yotland-rescue-full"
  exec "$REAL" "$@"
fi

mkdir -p "$state"
now=$(date +%s)
echo "$now" >> "$state/crashes"
n=$(awk -v t=$((now - 120)) '$1 >= t' "$state/crashes" | wc -l)
tail -n 50 "$state/crashes" > "$state/crashes.tmp" && mv "$state/crashes.tmp" "$state/crashes"

# shellcheck disable=SC2012
report=$(ls -t "${XDG_CACHE_HOME:-$HOME/.cache}"/hyprland/hyprlandCrashReport*.txt 2>/dev/null | head -1 || true)
echo "$(date +%H:%M) · restarted on your config, open apps were lost. Report: ${report:-none}" > "$state/crash-note"

if [ "$n" -le 2 ]; then
  exec "$REAL" "${args[@]}"
elif [ "$n" -le 4 ]; then
  exec "$REAL" "${args[@]}" --config "$RESCUE"
else
  exec "$REAL" "$@"
fi
