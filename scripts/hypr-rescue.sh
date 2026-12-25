# hypr-rescue: Hyprland froze. Run over ssh (ssh <host> hypr-rescue) or from a TTY.
# Saves evidence, then kills Hyprland → hypr-shim restarts it on the real config (3rd time in 2 min: rescue config). No reboot.
#   1. copy hyprland.log out of /run (a reboot wipes it)
#   2. SIGABRT → systemd-coredump records where it hung (coredumpctl info Hyprland)
#   3. SIGKILL if still alive
pid=$(pgrep -f 'bin/Hyprland' | head -1 || true)
if [ -z "$pid" ]; then echo "hypr-rescue: Hyprland not running"; exit 1; fi

out="$HOME/.local/state/hypr-crash/$(date +%F_%H%M%S)"
mkdir -p "$out"
for d in /run/user/"$(id -u)"/hypr/*/; do
  [ -f "$d/hyprland.log" ] && cp "$d/hyprland.log" "$out/$(basename "$d").log"
done
ps -o pid,stat,pcpu,etime,wchan:32 -L -p "$pid" > "$out/threads.txt" 2>&1 || true
echo "hypr-rescue: evidence in $out"

kill -ABRT "$pid"
for _ in $(seq 20); do kill -0 "$pid" 2>/dev/null || break; sleep 0.5; done
kill -0 "$pid" 2>/dev/null && kill -KILL "$pid"
echo "hypr-rescue: Hyprland stopped (pid $pid), restarting. Backtrace: coredumpctl info $pid"
