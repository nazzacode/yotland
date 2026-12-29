import json

def user(cmd):
    return f"su - yotland -c 'export XDG_RUNTIME_DIR=/run/user/1000; export HYPRLAND_INSTANCE_SIGNATURE=$(ls -t /run/user/1000/hypr | head -1); {cmd}'"

def hypr(what):
    return json.loads(machine.succeed(user(f"hyprctl -j {what}")))

def bar(timeout=180):
    """the bar, or a failure that shows what the shell said"""
    try:
        machine.wait_until_succeeds(user("hyprctl layers | grep -qE \"dms:bar|bar-plain\""), timeout=timeout)
    except Exception:
        machine.screenshot("no-bar")
        print("=" * 30, "NO BAR: the shell never drew it. Processes, layers, shell log", "=" * 30)
        for what in ("pgrep -af 'dms|quickshell'", user("hyprctl layers"), "tail -n 80 /run/user/1000/quickshell/by-id/*/log.log", "journalctl -b --no-pager | grep -iE 'dms|quickshell' | tail -n 80"):
            print(machine.execute(what)[1])
        raise

def dump():
    machine.execute("journalctl -b --no-pager > /tmp/journal; cp /run/user/1000/hypr/*/hyprland.log /tmp/hyprland.log")
    for f in ("journal", "hyprland.log"):
        try: machine.copy_from_vm(f"/tmp/{f}")
        except Exception: pass

try:
    machine.wait_for_unit("greetd.service")
    machine.wait_until_succeeds("ls /run/user/1000/hypr/*/.socket.sock", timeout=120)

    with subtest("the bar is up"):
        bar()
    with subtest("the first login says where to start; clicking it shows the keys"):
        machine.wait_until_succeeds(user("hyprctl layers | grep -q dms:notification-popup"), timeout=60)
        machine.sleep(3)
        machine.screenshot("0-welcome")
        popup = [l for m in hypr("layers").values() for lv in m["levels"].values() for l in lv if l["namespace"] == "dms:notification-popup"][0]
        machine.succeed(user(f"hyprctl dispatch \"hl.dsp.cursor.move({{ x = {popup['x'] + popup['w'] // 2}, y = {popup['y'] + popup['h'] // 2} }})\""))
        machine.sleep(1)
        for left in (2, 1, 0): # just after the login the shell may still be starting: a person clicks again
            machine.send_monitor_command("mouse_button 1"); machine.send_monitor_command("mouse_button 0")
            try: machine.wait_until_succeeds(user("hyprctl layers | grep -q yotland:sheet"), timeout=20); break
            except Exception:
                if not left: machine.screenshot("0-welcome-dead"); raise
        machine.sleep(2)
        machine.screenshot("0-welcome-clicked")
        machine.send_key("meta_l-slash")
        machine.sleep(2)
    with subtest("the leader is up"):
        machine.wait_until_succeeds("pgrep -f 'quickshell -p /etc/yotland/root/arpeggio/shell'", timeout=60)
    with subtest("the wallpaper is up"):
        # animated where the GPU can; here, on the CPU, one still frame of it
        machine.wait_until_succeeds(user("hyprctl layers | grep -qE \"neowall|wallpick-still\""), timeout=90)
    with subtest("the config loaded without errors"):
        errors = machine.succeed(user("hyprctl configerrors")).strip()
        assert errors in ("", "no errors"), errors
        machine.fail("test -e /home/yotland/.local/state/yotland/config-bad")
        assert hypr("getoption general:layout")["str"] == "lua:tabstack"
    with subtest("apps follow the shell between dark and light"):
        scheme = lambda: machine.succeed("su - yotland -c '. /etc/set-environment; export XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus; gsettings get org.gnome.desktop.interface color-scheme'")
        assert "prefer-dark" in scheme()
        machine.succeed(user("dms ipc call theme light"))
        machine.sleep(5)
        assert "prefer-dark" not in scheme()
        machine.screenshot("0-light")
        machine.succeed(user("dms ipc call theme dark"))
        machine.sleep(5)
        assert "prefer-dark" in scheme()
    with subtest("the portal runs and tells apps it is dark"):
        portal = "su - yotland -c 'export XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus; gdbus call --session --dest org.freedesktop.portal.Desktop --object-path /org/freedesktop/portal/desktop --method org.freedesktop.portal.Settings.ReadOne org.freedesktop.appearance color-scheme'"
        assert "uint32 1" in machine.succeed(portal)
    machine.sleep(10)
    machine.screenshot("1-desktop")
    state = "/home/yotland/.local/state/yotland"
    layer = lambda name: [l for m in hypr("layers").values() for lv in m["levels"].values() for l in lv if l["namespace"] == name]
    root = "/etc/yotland/root/bin"
    with subtest("the bar's letters are measured on the wallpaper"):
        ink = json.loads(machine.succeed(f"cat {state}/ink.json"))
        assert {"left", "mid", "right", "shade", "dock"} <= ink.keys(), ink
    with subtest("the dock stands on the empty workspace"):
        assert layer("dock-icons"), hypr("layers")
    with subtest("one size for everything"):
        now = json.loads(machine.succeed(f"cat {state}/design.json"))["bar"]
        machine.succeed(user(f"{root}/ui-size 9"))
        machine.sleep(3)
        machine.screenshot("1-size-9")
        assert json.loads(machine.succeed(f"cat {state}/design.json"))["bar"] > now
        machine.succeed(user(f"{root}/design size default"))
    with subtest("control centre, calendar, and the other looks of the bar"):
        for key, name in (("bracket_right", "control"), ("bracket_left", "calendar")):
            machine.send_key("meta_l-" + key)
            machine.sleep(3)
            machine.screenshot("1-" + name)
            machine.send_key("esc")
            machine.sleep(1)
        for look, back in (("set ws outlines", "set ws words"), ("set shade glass", "set shade fade"), ("style pills", "style plain")):
            machine.succeed(user(f"{root}/bars {look}"))
            machine.sleep(3)
            machine.screenshot("1-bar-" + look.split()[-1])
            machine.succeed(user(f"{root}/bars {back}"))
        machine.succeed(f"rm {state}/ink.json")
        machine.succeed(user(f"{root}/bars edge bottom"))
        machine.succeed(f"test -s {state}/ink.json") # measured again, at the other edge
        machine.sleep(3)
        machine.screenshot("1-bar-bottom")
        machine.succeed(user(f"{root}/bars edge top"))
        machine.sleep(2)

    with subtest("windows open as tabs"):
        for n in (1, 2):
            machine.send_key("meta_l-ret")
            for _ in range(60): # the first terminal can take 15 s on a busy host
                machine.sleep(1)
                if len(hypr("clients")) >= n: break
        machine.sleep(2)
        clients = hypr("clients")
        assert len(clients) == 2, clients
        assert all(len(c["grouped"]) == 2 for c in clients), clients
    machine.screenshot("2-tabs")

    with subtest("a tab pulled right becomes a column"):
        machine.send_key("meta_l-shift-l")
        machine.sleep(3)
        xs = {c["at"][0] for c in hypr("clients")}
        assert len(xs) == 2, xs
    machine.screenshot("3-columns")

    with subtest("Super + right-drag moves the border"):
        width = lambda: sorted((c["at"][0], c["size"][0]) for c in hypr("clients"))[0][1]
        to = lambda x, y: machine.succeed(user(f"hyprctl dispatch \"hl.dsp.cursor.move({{ x = {x}, y = {y} }})\""))
        before = width()
        left = min(hypr("clients"), key=lambda c: c["at"][0])
        x, y = left["at"][0] + left["size"][0] - 60, left["at"][1] + 200
        to(x, y)
        machine.send_monitor_command("sendkey meta_l 4000")
        machine.sleep(1)
        machine.send_monitor_command("mouse_button 2")
        for i in range(1, 6): to(x - 40 * i, y)
        machine.sleep(1)
        machine.send_monitor_command("mouse_button 0")
        machine.sleep(4)
        assert before - 260 < width() < before - 140, (before, width())
        machine.screenshot("3-dragged")
    with subtest("the picker opens, and the drop-down terminal"):
        machine.send_key("meta_l-w")
        machine.wait_until_succeeds(user("hyprctl layers | grep -q \"namespace: wallpick,\""), timeout=20)
        machine.sleep(6) # thumbnails
        machine.screenshot("3-wallpick")
        picker = "/home/yotland/.local/state/wallpick"
        machine.send_key("f")
        machine.send_key("p")
        machine.sleep(1)
        machine.succeed(f"grep -qx aurora.glsl {picker}/favourites", f"grep -qx frozen=1 {picker}/settings")
        machine.send_key("2")
        machine.sleep(2)
        machine.screenshot("3-wallpick-favourites")
        machine.send_key("p")
        machine.send_key("esc")
        machine.sleep(1)
        machine.send_key("meta_l-shift-ret")
        machine.wait_until_succeeds(user("hyprctl clients | grep -q tabstack.term"), timeout=30)
        machine.sleep(2)
        machine.screenshot("3-dropdown")
        machine.send_key("meta_l-shift-ret")
        machine.sleep(2)
    with subtest("tapping Super opens the leader"):
        machine.send_key("meta_l")
        machine.sleep(2)
        machine.succeed(user("hyprctl submap | grep -qx arp"))
    machine.screenshot("4-leader")
    machine.send_key("esc")

    with subtest("overview, and every window side by side"):
        machine.send_key("meta_l-o")
        machine.sleep(4)
        machine.succeed(user("hyprctl layers | grep -q yotland:overview"))
        machine.screenshot("4-overview")
        machine.send_key("esc")
        machine.sleep(2)
        machine.fail(user("hyprctl layers | grep -q yotland:overview"))
        machine.send_key("meta_l", 0.05)
        machine.sleep(0.15)
        machine.send_key("meta_l", 0.05)
        machine.sleep(4)
        machine.succeed(user("hyprctl layers | grep -q yotland:overview"))
        machine.screenshot("4-expose")
        machine.send_key("esc")
        machine.sleep(2)

    with subtest("the settings window sets the size"):
        for k in ("meta_l", "comma", "s"):
            machine.send_key(k)
            machine.sleep(1)
        window = user("hyprctl clients | grep -q title:.Settings")
        machine.wait_until_succeeds(window, timeout=15)
        machine.sleep(2)
        machine.screenshot("4-settings-first")
        machine.send_chars("size") # letters search
        machine.sleep(1)
        machine.screenshot("4-settings")
        size = "python3 -c 'import json; print(json.load(open(\"/home/yotland/.local/state/yotland/design.json\")))'"
        old = machine.succeed(size)
        machine.send_key("right")
        machine.sleep(4)
        assert machine.succeed(size) != old, old
        machine.send_key("left")
        machine.sleep(3)
        machine.send_key("esc") # the search, then the window
        machine.sleep(1)
        machine.send_key("esc")
        machine.sleep(1)
        machine.fail(window)

    with subtest("Super+D: a sum, Enter copies the answer; files by name"):
        machine.succeed("su - yotland -c 'mkdir -p ~/Documents; touch ~/Documents/quince.txt'")
        machine.succeed("su - yotland -c '/etc/yotland/root/bin/find-files quin' | grep -q quince.txt")
        machine.send_key("meta_l-d")
        machine.sleep(3)
        machine.send_chars("quin")
        machine.sleep(3)
        machine.screenshot("4-bar-file")
        for _ in range(4):
            machine.send_key("backspace")
        machine.send_chars("12*12")
        machine.sleep(2)
        machine.screenshot("4-bar-sum")
        machine.send_key("ret")
        machine.sleep(2)
        machine.succeed(user("WAYLAND_DISPLAY=wayland-1 wl-paste | grep -qx 144"))

    with subtest("Super+/ shows the key sheet"):
        machine.send_key("meta_l-slash")
        machine.sleep(3)
        machine.succeed(user("hyprctl layers | grep -q yotland:sheet"))
        rows = json.loads(machine.succeed("cat /home/yotland/.local/state/yotland/keys.json"))["rows"]
        assert any(r["group"] == "Windows" for r in rows), "the sheet has only the leader's keys"
    machine.screenshot("5-keys")
    machine.send_key("meta_l-slash")
    machine.sleep(2)

    with subtest("closing a maximised tab gives the column beside it back"):
        here = lambda: [c for c in hypr("clients") if c["workspace"]["id"] == 1] # not the drop-down terminal
        machine.send_key("meta_l-h")
        machine.sleep(1)
        machine.send_key("meta_l-ret")
        for _ in range(60):
            machine.sleep(1)
            if len(here()) == 3: break
        machine.sleep(2)
        tiles = here()
        assert len({c["at"][0] for c in tiles}) == 2 and sorted(len(c["grouped"]) for c in tiles)[1:] == [2, 2], tiles
        machine.succeed(user("hyprctl dispatch \"hl.dsp.window.fullscreen({ mode = \\\"maximized\\\" })\""))
        machine.sleep(2)
        assert any(c["fullscreen"] for c in here()), here()
        machine.send_key("meta_l-q")
        machine.sleep(4)
        tiles = here()
        assert len(tiles) == 2 and all(c["visible"] and not c["fullscreen"] for c in tiles), tiles
        machine.screenshot("6-maximised-closed")

    with subtest("the lock: a still of the wallpaper, no for a wrong word, open for the right one"):
        def locked(): return "true" in machine.succeed(user("hyprctl -j locked")).lower()
        def until(f, say):
            for _ in range(40):
                if f(): return
                machine.sleep(0.5)
            raise Exception(say)
        look = json.loads(machine.succeed(f"cat {state}/lock.json"))
        assert look["picture"].endswith(".jpg") and {"clock", "corner", "status", "box"} <= look.keys(), look
        for how in ("measured", "broken"): # a picture that is gone and a file full of rubbish must not keep anyone out, or in
            if how == "broken": machine.succeed(f"head -c 4000 /dev/urandom > {state}/lock.json")
            machine.send_key("meta_l-esc")
            until(locked, "does not lock")
            machine.sleep(4)
            machine.screenshot("8-lock-" + how)
            machine.send_chars("wrong-word\n", delay=0.05)
            machine.sleep(5)
            assert locked(), "a wrong word opened it"
            machine.send_chars("yotland\n", delay=0.05)
            until(lambda: not locked(), "the right word does not open it")
            machine.sleep(2)
        machine.send_key("meta_l-esc")
        until(locked, "does not lock")
        machine.sleep(4)
        machine.send_chars("wrong-word\nyotland\n", delay=0.05) # no pause: the second word is typed while the first is being checked
        until(lambda: not locked(), "the right word straight after a wrong one does not open it")
        machine.sleep(2)

    with subtest("the dock shows a live picture of the window under the pointer, from another workspace"):
        go = lambda ws: machine.succeed(user(f"hyprctl dispatch \"hl.dsp.focus({{ workspace = {ws} }})\""))
        colours = {"Red": (0xd0, 0x20, 0xa0), "Green": (0x20, 0xc0, 0x40)}
        go(3)
        for title, c in colours.items():
            n = len(hypr("clients"))
            machine.succeed(user(f"hyprctl dispatch \"hl.dsp.exec_cmd([[foot --config=/dev/null --title={title} -o locked-title=yes -o colors-dark.background={'%02x%02x%02x' % c}]])\""))
            for _ in range(30):
                machine.sleep(1)
                if len(hypr("clients")) > n: break
        go(4)
        machine.sleep(3)
        machine.execute(user("mkfifo /tmp/mouse; WAYLAND_DISPLAY=wayland-1 setsid -f sh -c \"exec python3 /etc/mouse.py 1920 1080 <> /tmp/mouse > /tmp/mouse.log 2>&1\""))
        machine.sleep(1)
        def seen(colour):
            """share of the screen in this colour, from QEMU's side"""
            f = machine.state_dir / "screen.ppm"
            machine.send_monitor_command(f"screendump {f}")
            machine.sleep(1)
            d = f.read_bytes()[-1920 * 1080 * 3:]
            px = [d[i:i + 3] for i in range(0, len(d), 3 * 37)]
            return sum(all(abs(a - b) < 24 for a, b in zip(p, colour)) for p in px) / len(px)
        def to(x, y):
            for d in (3, 0): machine.succeed(user(f"echo {x - d} {y} > /tmp/mouse"))
            machine.sleep(3)
        assert all(seen(c) < .001 for c in colours.values()), "a colour of its own"
        found = {}
        for x in range(980, 1400, 20): # the last icons: windows of programs that are not pinned
            to(x, 1036)
            for title, c in colours.items():
                if title not in found and seen(c) > .005:
                    found[title] = x
                    machine.screenshot("7-dock-" + title.lower())
            if len(found) == 2: break
        assert len(found) == 2 and found["Red"] < found["Green"], found
        to(960, 400)
        assert all(seen(c) < .001 for c in colours.values()), "the picture stays"
        go(1)

    with subtest("the shell comes back when it dies, and when Quickshell crashes"):
        machine.succeed(user("dms kill"))
        machine.wait_until_fails(user("hyprctl layers | grep -qE \"dms:bar|bar-plain\""), timeout=20)
        bar(60)
        machine.sleep(5)
        shell = "pgrep -f '[q]uickshell -p [^ ]*/danklinux-shell/'"
        old = machine.succeed(shell).split()
        machine.succeed("kill -SEGV " + " ".join(old))
        machine.wait_until_succeeds(f"{shell} | grep -vxE '{'|'.join(old)}'", timeout=180) # 4 s when calm; writing its 900 MB of memory down first takes long beside other builds
        bar(60)
        machine.sleep(5)
        assert len(machine.succeed(shell).split()) == 1, "two shells"

    with subtest("a message sent the moment the shell takes messages is drawn"):
        popup = "hyprctl layers | grep -q dms:notification-popup"
        machine.succeed(user("dms ipc call notifications clearAll"))
        machine.wait_until_fails(user(popup), timeout=20)
        machine.succeed(user("dms kill"))
        machine.wait_until_fails(user("hyprctl layers | grep -q dms:bar"), timeout=20)
        machine.succeed(user("gdbus wait --session --timeout 60 org.freedesktop.Notifications; notify-send -t 0 Early first"))
        machine.wait_until_succeeds(user(popup), timeout=15)
        machine.succeed(user("dms ipc call notifications clearAll"))
        bar(60)

    with subtest("a typo in tree.lua costs the menu's changes, not the config"):
        machine.succeed(user("mkdir -p ~/.config/yotland && echo \"return nonsense(\" > ~/.config/yotland/tree.lua && hyprctl reload"))
        machine.sleep(4)
        machine.fail("test -e /home/yotland/.local/state/yotland/config-bad")
        assert "\"d\"" in machine.succeed("cat /home/yotland/.local/state/yotland/apgo.json"), "no menu"
        machine.succeed(user("rm ~/.config/yotland/tree.lua && hyprctl reload"))

    with subtest("the lock screen refuses a wrong password and takes the right one"):
        locked = lambda: "true" in machine.succeed(user("dms ipc call lock isLocked"))
        machine.send_key("meta_l-esc")
        machine.sleep(4)
        assert locked(), "not locked"
        machine.send_chars("wrong\n", delay=0.1)
        machine.sleep(5)
        assert locked(), "a wrong password opened it"
        machine.screenshot("6-locked")
        machine.send_chars("yotland\n", delay=0.1)
        machine.sleep(6)
        assert not locked(), "the right password is refused"

    with subtest("log out, then log in with a password"):
        machine.execute(user('hyprctl dispatch "hl.dsp.exit()"'))
        machine.wait_until_succeeds("pgrep -x tuigreet", timeout=60)
        machine.sleep(4)
        machine.screenshot("6-login")
        machine.send_chars("yotland\n", delay=0.1)
        machine.sleep(3)
        machine.send_chars("yotland\n", delay=0.1)
        bar()
        machine.sleep(15)
        machine.succeed(portal)
        machine.fail(user("hyprctl layers | grep -q dms:notification-popup")) # the welcome is shown once
finally:
    dump()
