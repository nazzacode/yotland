import collections, time

def user(cmd):
    return f"su - {USER} -c 'export XDG_RUNTIME_DIR=/run/user/1000; export HYPRLAND_INSTANCE_SIGNATURE=$(ls -t /run/user/1000/hypr | head -1); {cmd}'"

def screen(top, bottom):
    """pixels of these rows, from QEMU's side: asking the guest for a picture would make it draw, which is what we test"""
    f = machine.state_dir / "screen.ppm"
    f.unlink(missing_ok=True)
    machine.send_monitor_command(f"screendump {f}")
    d = b""
    for _ in range(50):
        time.sleep(0.2)
        d = f.read_bytes() if f.exists() else b""
        if len(d) >= 1920 * 1080 * 3: break
    d = d[-1920 * 1080 * 3:][1920 * 3 * top:1920 * 3 * bottom]
    return [d[i:i + 3] for i in range(0, len(d), 3 * 7)]

def until(what, test, timeout):
    end = time.time() + timeout
    while not test():
        if time.time() > end:
            machine.screenshot("failed")
            raise Exception(f"{what}: not on the screen after {timeout} s")
        time.sleep(1)

def not_empty():
    # the middle and a hint: more than a few pixels differ from the most common colour
    px = screen(0, 480)
    return len(px) - collections.Counter(px).most_common(1)[0][1] > 300

machine.wait_until_succeeds("ls /run/user/1000/hypr/*/.socket.sock", timeout=180)

with subtest("something is on the screen before a key is pressed"):
    machine.wait_until_succeeds(f"test -e /home/{USER}/.local/state/yotland/welcomed", timeout=180)
    until("a hint", not_empty, 20)
    machine.screenshot("1-first-screen")
with subtest("the config loaded without errors"):
    errors = machine.succeed(user("hyprctl configerrors")).strip()
    assert errors in ("", "no errors"), errors
with subtest("Super+D opens a launcher, and it is drawn"):
    before = screen(400, 600)
    drawn = lambda: sum(a != b for a, b in zip(before, screen(400, 600))) > 3000
    machine.send_key("meta_l-d")
    try: until("the launcher", drawn, 30)
    except Exception:
        # fuzzel now and then closes its own file as it starts and dies of it ("shm: failed to seal"); only that is worth a second press
        machine.succeed("journalctl -b | grep -q 'fuzzel.*Protocol error'")
        print("fuzzel crashed as it started; pressed again")
        machine.send_key("meta_l-d")
        until("the launcher, second press", drawn, 30)
    machine.sleep(2)
    machine.screenshot("2-launcher")
    machine.succeed(user("hyprctl layers | grep -qE \"spotlight|launcher\""))
    machine.send_key("esc")
    machine.sleep(2)
with subtest("Super+Enter opens a terminal"):
    machine.send_key("meta_l-ret")
    machine.wait_until_succeeds(user("hyprctl clients | grep -q ghostty"), timeout=90)
    machine.sleep(3)
if LEADER:
    with subtest("Super+/ shows the keys"):
        machine.send_key("meta_l-slash")
        machine.wait_until_succeeds(user("hyprctl layers | grep -q yotland:sheet"), timeout=30)
        machine.sleep(2)
machine.screenshot("3-terminal")
