# nix-sync [check|apply|log]: says when a newer Yotland is on GitHub, and installs it when you press Update. Nothing is installed by itself.
# The menu behind the mark in the bar reads $XDG_RUNTIME_DIR/nix-sync/state (ok | due <n> | updating | failed | logout | reboot) and calls this by name.
run=${XDG_RUNTIME_DIR:-/tmp}/nix-sync; keep=${XDG_STATE_HOME:-$HOME/.local/state}/nix-sync
etc=${YOTLAND_TEST_ROOT:-}/etc; sys=${YOTLAND_TEST_ROOT:-}/run; new=${YOTLAND_TEST_ROOT:-}/nix/var/nix/profiles/system
mkdir -p "$run" "$keep"
me=$(readlink -f "$0")

setstate() { echo "$*" > "$run/state"; }
here() { local v; read -r _ v < "$etc/yotland/version" || true; echo "${v%-dirty}"; }        # the commit this system was made from
say() { notify-send -a Yotland -i software-update-available "$@" || true; }

# where /etc/nixos takes Yotland from: "owner/repo branch". Nothing for a stick, a folder, or a flake that names it otherwise
source_() {
  jq -r '.nodes as $n | $n[.root].inputs.yotland | strings | $n[.].original | select(.type == "github") | "\(.owner)/\(.repo) \(.ref // "HEAD")"' "$etc/nixos/flake.lock" 2>/dev/null || true
}
# how many commits it is ahead of this one. Fails without internet
newer() {
  local repo ref
  read -r repo ref <<< "$1"
  curl -sf --max-time 20 "https://api.github.com/repos/$repo/compare/$(here)...$ref" | jq -er '.ahead_by'
}
# what an update still wants
unfinished() {
  if [ "$(readlink -f "$new")" != "$(readlink -f "$sys/current-system")" ] || [ "$(readlink -f "$sys/booted-system/kernel")" != "$(readlink -f "$sys/current-system/kernel")" ]; then echo reboot
  elif [ "$(cat "$run/session")" != "$(here)" ]; then echo logout; fi
}

check() {
  exec 9> "$run/lock"; flock -n 9 || return 0 # an update runs
  [ -s "$run/session" ] || here > "$run/session" # $XDG_RUNTIME_DIR goes away when you log out
  local src n u; src=$(source_)
  u=$(unfinished); [ -z "$u" ] || { setstate "$u"; return 0; }
  [ -n "$src" ] && [ -n "$(here)" ] || { setstate ok; return 0; }
  n=$(newer "$src") || { [ -s "$run/state" ] || setstate ok; return 0; }
  [ "$n" -gt 0 ] || { setstate ok; return 0; }
  [ "$(cat "$run/state" 2>/dev/null)" = failed ] || setstate "due $n"
  # the line on the right comes once a day at most; the menu always has it
  [ -z "$(find "$keep/shown" -mmin -1200 2>/dev/null)" ] || return 0
  touch "$keep/shown"
  systemd-run --user --quiet --collect --unit=nix-sync-prompt "$me" prompt "$n" || true
}

# it stays until you press it or close it: a message in the first seconds after a login is easily missed
# a title and no text: a click on the text under a title does nothing, or only unfolds it (NotificationPopup.qml)
prompt() {
  say "Update ready · click to install" "" -p -t 0 -A default=Update --wait > "$run/prompt"
  if grep -qx default "$run/prompt"; then apply; fi
}
# started from the menu: the message is answered
answered() {
  [ -s "$run/prompt" ] || return 0
  local id; read -r id < "$run/prompt"
  busctl --user call org.freedesktop.Notifications /org/freedesktop/Notifications org.freedesktop.Notifications CloseNotification u "$id" > /dev/null 2>&1 || true
  rm -f "$run/prompt"
}

# in a terminal: it asks for your password, and you see what it does
apply() { exec "$YOTLAND_TERMINAL" -e "$me" window; }

window() {
  exec 9> "$run/lock"; flock -n 9 || { echo "An update is running already."; sleep 3; return 0; }
  setstate updating; answered; printf '\e]0;Update\a'
  trap 'setstate failed' EXIT # the window was closed half-way
  if script -qec "yotland-help update" "$keep/last.log" 9>&-; then
    trap - EXIT
    local u; u=$(unfinished); setstate "${u:-ok}"
    flock -u 9
    [ -z "$u" ] || systemd-run --user --quiet --collect --unit=nix-sync-finish "$me" finish "$u" || true
  fi
  read -rp "Press Enter to close this window: " || true
}

# a click beside the buttons is the first of them, so that is Later
finish() {
  if [ "$1" = reboot ]; then
    [ "$(say "Restart to finish the update" "Point here for the button." -t 0 -A later=Later -A go="Restart now" --wait)" != go ] || systemctl reboot
  else
    [ "$(say "Log out to finish the update" "Point here for the button." -t 0 -A later=Later -A go="Log out now" --wait)" != go ] || loginctl terminate-session "$(loginctl show-user "$USER" -p Display --value)"
  fi
}

case ${1:-check} in
  check) check ;; prompt) prompt "$2" ;; apply) apply ;; window) window ;; finish) finish "$2" ;;
  log) exec "$YOTLAND_TERMINAL" -e less -R +G "$keep/last.log" ;;
  *) echo "nix-sync [check|apply|log]"; exit 2 ;;
esac
