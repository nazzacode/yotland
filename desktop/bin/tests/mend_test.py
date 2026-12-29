import importlib.machinery, importlib.util, os, pathlib
f = str(pathlib.Path(__file__).parent.parent / "yot-mend"); l = importlib.machinery.SourceFileLoader("mend", f)
m = importlib.util.module_from_spec(importlib.util.spec_from_loader("mend", l)); l.exec_module(m)
assert m.name("/nix/store/x-quickshell-0.3.0/bin/.quickshell-wrapped") == "quickshell" and m.name("yot-calendar.service") == "yot-calendar"
live = f"A=1\nXDG_RUNTIME_DIR=/run/user/{os.getuid()}\nB=2"
r = {"MESSAGE_ID": m.DIED, "__REALTIME_TIMESTAMP": "1798250000000000", "COREDUMP_EXE": "/bin/zen", "COREDUMP_SIGNAL_NAME": "SIGSEGV", "COREDUMP_ENVIRON": live, "COREDUMP_PID": "7"}
e = m.event(r); assert e["what"] == "zen" and "coredumpctl info 7" in m.task(e) and m.words(e).startswith("Closed by itself")
assert m.event({**r, "COREDUMP_ENVIRON": "XDG_RUNTIME_DIR=/tmp/r3.x"}) is None                       # a rig's crash
assert m.event({**r, "COREDUMP_ENVIRON": live.replace("/run", "/run/run")}) is None
assert m.event({"MESSAGE_ID": m.FAILED, "USER_UNIT": "yot-calendar.service"})["how"] == "failed"
assert m.event({"MESSAGE_ID": m.FAILED, "USER_UNIT": "app-x@1.service"}) is None and m.event({}) is None
assert m.fresh({}, e) and not m.fresh({"zen": e["when"] - 60}, e) and m.fresh({"zen": e["when"] - m.QUIET}, e)
print("mend ok")
