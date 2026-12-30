# scripts/yotland-update.sh with stand-ins for GitHub, notifications and systemd
set -euo pipefail
T=$(mktemp -d); R=$T/root; export YOTLAND_TEST_ROOT=$R XDG_RUNTIME_DIR=$T/run XDG_STATE_HOME=$T/state YOTLAND_TERMINAL=true USER=ada
mkdir -p "$T/bin" "$T/run" "$R/etc/nixos" "$R/etc/yotland" "$R/run" "$R/nix/var/nix/profiles" "$T"/gen{1,2}
touch "$T"/gen1/kernel "$T"/gen2/kernel
stub() { printf '#!%s\n%s\n' "$BASH" "$2" > "$T/bin/$1"; chmod +x "$T/bin/$1"; }
stub curl "echo \"\$*\" >> $T/asked; [ -e $T/json ] && cat $T/json"
stub systemd-run "echo \"\$*\" >> $T/started"
stub notify-send "echo 7; echo default" # pressed
stub busctl "echo \"\$*\" >> $T/closed"
stub term "echo \"\$*\" >> $T/opened"; export YOTLAND_TERMINAL=$T/bin/term
stub yotland-help "exit \$(cat $T/result)"
export PATH=$T/bin:$PATH
printf '#!%s\nset -euo pipefail\n' "$BASH" > "$T/nix-sync"; cat "$(dirname "$0")/../scripts/yotland-update.sh" >> "$T/nix-sync"; chmod +x "$T/nix-sync"
link() { ln -sfn "$T/$1" "$R/run/booted-system"; ln -sfn "$T/$2" "$R/run/current-system"; ln -sfn "$T/$3" "$R/nix/var/nix/profiles/system"; }
version() { echo "2026.12.29 $1" > "$R/etc/yotland/version"; }
sees() { "$T/nix-sync" "${2:-check}" < /dev/null; local s; s=$(cat "$T/run/nix-sync/state"); [ "$s" = "$1" ] || { echo "line ${BASH_LINENO[0]}: the menu reads '$s', not '$1'"; exit 1; }; }
count() { [ -e "$T/$1" ] && wc -l < "$T/$1" || echo 0; }

link gen1 gen1 gen1; version aaaaaaa
sees ok; [ "$(count asked)" = 0 ] # the stick: no flake, so nobody is asked
echo '{"root":"root","nodes":{"root":{"inputs":{"yotland":"yotland"}},"yotland":{"original":{"type":"path","path":"/x"}}}}' > "$R/etc/nixos/flake.lock"
sees ok; [ "$(count asked)" = 0 ] # a folder
echo '{"root":"root","nodes":{"root":{"inputs":{"yotland":"yotland"}},"yotland":{"original":{"type":"github","owner":"o","repo":"r"}}}}' > "$R/etc/nixos/flake.lock"
sees ok; grep -q 'repos/o/r/compare/aaaaaaa...HEAD' "$T/asked" # no internet: quiet
echo '{"ahead_by":0}' > "$T/json"; sees ok; [ ! -e "$T/started" ]
echo '{"ahead_by":3}' > "$T/json"; sees "due 3"; grep -q "prompt 3" "$T/started"
sees "due 3"; [ "$(count started)" = 1 ] # said once a day
"$T/nix-sync" prompt 3; grep -q "nix-sync window" "$T/opened" # a click anywhere on it
echo 1 > "$T/result"; sees failed window; sees failed # stays until it worked
grep -q "CloseNotification u 7" "$T/closed"; [ ! -e "$T/run/nix-sync/prompt" ] # the message goes when the update starts
echo 0 > "$T/result"; version bbbbbbb; echo '{"ahead_by":0}' > "$T/json"; sees logout window; grep -q "finish logout" "$T/started"
sees logout; rm "$T/run/nix-sync/session"; sees ok # logged out and in
link gen1 gen1 gen2; sees reboot # built for the next start
link gen1 gen2 gen2; sees reboot # another kernel
link gen2 gen2 gen2; sees ok
echo "updates: ok"
