# yot-config: Hyprland config helper.
#   check [dir]   syntax of every module + tests/*.lua (pre-commit hook). dir = config root
#   status        is the repo config marked bad? recent crashes
#   retry         forget "config bad", load the repo config again
state="${XDG_STATE_HOME:-$HOME/.local/state}/yotland"
repo="${YOTLAND_DIR:-/etc/yotland/root}"

case "${1:-status}" in
  check)
    root="${2:-$repo}"
    cd "$root/hypr"
    for f in "$root"/hypr/*.lua "$root"/leader/*.lua; do
      [ -f "$f" ] && luac -p "$f"
    done
    for t in tests/*_test.lua; do lua "$t" . ; done
    ;;
  status)
    if [ -f "$state/config-bad" ]; then echo "repo config marked bad: $(head -3 "$state/config-bad.err" 2>/dev/null)"; else echo "repo config: ok"; fi
    echo "crashes, last 5:"
    if [ -f "$state/crashes" ]; then tail -n 5 "$state/crashes" | while read -r t; do date -d "@$t" '+  %F %T'; done; fi
    ;;
  retry)
    rm -f "$state/config-bad" "$state/config-bad.err" "$state/loading"
    # shellcheck disable=SC2012
    sig=$(ls -t "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/hypr" 2>/dev/null | head -1 || true)
    HYPRLAND_INSTANCE_SIGNATURE="$sig" env -u LD_LIBRARY_PATH hyprctl reload > /dev/null 2>&1 || echo "yot-config: no live Hyprland, applies at next login" >&2
    ;;
  *)
    echo "usage: yot-config check [dir] | status | retry" >&2
    exit 1
    ;;
esac
