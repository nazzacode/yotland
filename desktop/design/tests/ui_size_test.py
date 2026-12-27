"""ui-size + dms-design in a scratch home: notches, what the shell's settings get, what stays yours. python3 ui_size_test.py"""
import json, os, subprocess, sys, tempfile
from pathlib import Path
BIN = Path(__file__).resolve().parents[2] / "bin"
with tempfile.TemporaryDirectory() as h:
    env = {"PATH": os.environ["PATH"], "HOME": h, "XDG_RUNTIME_DIR": h}  # no Hyprland to talk to
    st, cfg = Path(h) / ".local/state/yotland", Path(h) / ".config/DankMaterialShell/settings.json"
    st.mkdir(parents=True); cfg.parent.mkdir(parents=True)
    (st / "bar-layout").write_text("5\n")
    cfg.write_text(json.dumps({"dockGroupByApp": True, "dockIconSize": 32, "clockFormat": "mine", "barConfigs": [{"id": "default", "leftWidgets": ["mine"]}]}))
    run = lambda *a: subprocess.run([sys.executable, *map(str, a)], env=env, capture_output=True, text=True)
    ui = lambda *a: run(BIN / "ui-size", *a).stdout.strip()
    dock = lambda: [json.loads(cfg.read_text())[k] for k in ("dockIconSize", "dockMargin", "dockSpacing", "dockBottomGap")]
    (st / "size.json").write_text('{"size": 1.15, "corner": 6}')
    assert ui() == "5"  # a size between two notches
    run(BIN / "dms-design"); assert dock() == [42, 14, 14, 2], dock()
    s = json.loads(cfg.read_text()); assert s["dockGroupByApp"] is False and s["dockSmartAutoHide"] is True and s["clockFormat"] == "mine" and s["barConfigs"][0]["leftWidgets"] == ["mine"]
    cfg.write_text(json.dumps({**s, "dockGroupByApp": True, "dockSmartAutoHide": False})); run(BIN / "dms-design")
    assert json.loads(cfg.read_text())["dockGroupByApp"] is True and json.loads(cfg.read_text())["dockSmartAutoHide"] is False  # given once, then yours
    assert [ui("+"), ui("-"), ui("-")] == ["6", "5", "4"] and ui("9") == ui("+") == "9" and ui("1") == ui("-") == "1" and ui("5") == "5"
    assert dock() == [42, 14, 14, 2] and json.loads((st / "size.json").read_text())["corner"] == 6
    assert json.loads((st / "design.json").read_text())["label"] == 19
    assert ui("x") == "" and ui() == "5" and ui("show") == "5"
print("ui-size ok")
