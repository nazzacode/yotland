#!/usr/bin/env python3
"""find-files: what it finds, what it never shows, what comes first"""
import importlib.machinery, importlib.util, pathlib, shutil, subprocess, sys, tempfile
B = pathlib.Path(__file__).resolve().parents[1] / "find-files"
l = importlib.machinery.SourceFileLoader("ff", str(B)); m = importlib.util.module_from_spec(importlib.util.spec_from_loader("ff", l)); l.exec_module(m)
if not shutil.which("fd"): sys.exit("fd is not here: not tested")
with tempfile.TemporaryDirectory() as h:
    p = pathlib.Path(h)
    for f in ("Documents/Letter to Ada.odt", "Documents/old/letter.txt", "Documents/newsletter.md", ".hidden/letter.txt", "x/node_modules/letter.js", "Documents/ada.txt"):
        (p / f).parent.mkdir(parents=True, exist_ok=True); (p / f).touch()
    names = lambda *w: [pathlib.Path(x).name for x in sorted(m.looks(list(w), h), key=lambda x: m.rank(x, list(w), h))]
    assert names("letter") == ["letter.txt", "Letter to Ada.odt", "newsletter.md"], names("letter")
    assert names("ada", "letter") == ["Letter to Ada.odt"], names("ada", "letter")
    assert names("--version") == [] and names("$(id)") == []
print("find-files: ok")
