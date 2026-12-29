import json

def user(cmd):
    return f"su - yotland -c 'export XDG_RUNTIME_DIR=/run/user/1000; export HYPRLAND_INSTANCE_SIGNATURE=$(ls -t /run/user/1000/hypr | head -1); {cmd}'"

def hypr(what):
    return json.loads(machine.succeed(user(f"hyprctl -j {what}")))

def bar(timeout=180):
    """the bar, or a failure that shows what the shell said"""
    try:
        machine.wait_until_succeeds(user("hyprctl layers | grep -q dms:bar"), timeout=timeout)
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
        machine.send_monitor_command("mouse_button 1"); machine.send_monitor_command("mouse_button 0")
        machine.wait_until_succeeds(user("hyprctl layers | grep -q arpeggio:sheet"), timeout=15)
        machine.sleep(2)
        machine.screenshot("0-welcome-clicked")
        machine.send_key("meta_l-slash")
        machine.sleep(2)
    with subtest("the leader is up"):
        machine.wait_until_succeeds("pgrep -f 'quickshell -p /etc/yotland/arpeggio/shell'", timeout=60)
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
        machine.succeed(user("hyprctl layers | grep -q arpeggio:popup"))
    machine.screenshot("4-leader")
    machine.send_key("esc")

    with subtest("Super+/ shows the key sheet"):
        machine.send_key("meta_l-slash")
        machine.sleep(3)
        machine.succeed(user("hyprctl layers | grep -q arpeggio:sheet"))
        rows = json.loads(machine.succeed("cat /home/yotland/.local/state/arpeggio/keys.json"))["rows"]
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
        machine.send_key("meta_l-m")
        machine.sleep(2)
        assert any(c["fullscreen"] for c in here()), here()
        machine.send_key("meta_l-q")
        machine.sleep(4)
        tiles = here()
        assert len(tiles) == 2 and all(c["visible"] and not c["fullscreen"] for c in tiles), tiles
        machine.screenshot("6-maximised-closed")

    with subtest("the shell comes back when it dies, and when Quickshell crashes"):
        machine.succeed(user("dms kill"))
        machine.wait_until_fails(user("hyprctl layers | grep -q dms:bar"), timeout=20)
        bar(60)
        machine.sleep(5)
        shell = "pgrep -f '[q]uickshell -p [^ ]*/danklinux-shell/'"
        old = machine.succeed(shell).split()
        machine.succeed("kill -SEGV " + " ".join(old))
        machine.wait_until_succeeds(f"{shell} | grep -vxE '{'|'.join(old)}'", timeout=60)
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
        assert "\"d\"" in machine.succeed("cat /home/yotland/.local/state/arpeggio/tree.json"), "no menu"
        machine.succeed(user("rm ~/.config/yotland/tree.lua && hyprctl reload"))

    with subtest("the menu follows the glass level while it is open"):
        machine.send_key("meta_l")
        machine.sleep(1)
        machine.succeed(user("/etc/yotland/root/bin/glass-level 1"))
        machine.wait_until_succeeds("grep -q '\"glass\":1' /home/yotland/.local/state/arpeggio/tree.json", timeout=15)
        machine.send_key("esc")
        machine.succeed(user("/etc/yotland/root/bin/glass-level default"))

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
