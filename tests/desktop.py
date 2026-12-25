import json

def user(cmd):
    return f"su - yotland -c 'export XDG_RUNTIME_DIR=/run/user/1000; export HYPRLAND_INSTANCE_SIGNATURE=$(ls -t /run/user/1000/hypr | head -1); {cmd}'"

def hypr(what):
    return json.loads(machine.succeed(user(f"hyprctl -j {what}")))

def dump():
    machine.execute("journalctl -b --no-pager > /tmp/journal; cp /run/user/1000/hypr/*/hyprland.log /tmp/hyprland.log")
    for f in ("journal", "hyprland.log"):
        try: machine.copy_from_vm(f"/tmp/{f}")
        except Exception: pass

try:
    machine.wait_for_unit("greetd.service")
    machine.wait_until_succeeds("ls /run/user/1000/hypr/*/.socket.sock", timeout=120)

    with subtest("the bar is up"):
        machine.wait_until_succeeds(user("hyprctl layers | grep -q dms:bar"), timeout=180)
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
        machine.wait_until_succeeds(user("hyprctl layers | grep -qi neowall || dms ipc call wallpaper get | grep -q still.png"), timeout=90)
    with subtest("the config loaded without errors"):
        errors = machine.succeed(user("hyprctl configerrors")).strip()
        assert errors in ("", "no errors"), errors
        machine.fail("test -e /home/yotland/.local/state/yotland/config-bad")
        assert hypr("getoption general:layout")["str"] == "lua:colonnade"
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
        for _ in range(2):
            machine.send_key("meta_l-ret")
            machine.sleep(8)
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

    with subtest("log out, then log in with a password"):
        machine.execute(user('hyprctl dispatch "hl.dsp.exit()"'))
        machine.wait_until_succeeds("pgrep -x tuigreet", timeout=60)
        machine.sleep(4)
        machine.screenshot("6-login")
        machine.send_chars("yotland\n", delay=0.1)
        machine.sleep(3)
        machine.send_chars("yotland\n", delay=0.1)
        machine.wait_until_succeeds(user("hyprctl layers | grep -q dms:bar"), timeout=120)
        machine.sleep(15)
        machine.succeed(portal)
        machine.fail(user("hyprctl layers | grep -q dms:notification-popup")) # the welcome is shown once
finally:
    dump()
