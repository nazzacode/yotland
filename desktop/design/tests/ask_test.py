"""bin/ask without a model, a network or a desktop: python3 desktop/design/tests/ask_test.py"""
import json, os, subprocess, sys, tempfile, threading
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

ASK = Path(__file__).resolve().parents[2] / "bin/ask"
replies, asked = [], []


class Fake(BaseHTTPRequestHandler):
    def do_POST(self):
        asked.append(json.loads(self.rfile.read(int(self.headers["content-length"]))))
        body = json.dumps(replies.pop(0)).encode()
        self.send_response(200); self.send_header("content-length", str(len(body))); self.end_headers(); self.wfile.write(body)
    log_message = lambda *a: None


srv = HTTPServer(("127.0.0.1", 0), Fake); threading.Thread(target=srv.serve_forever, daemon=True).start()
tmp = Path(tempfile.mkdtemp()); log = tmp / "log"
FAKES = {"playerctl": "", "wpctl": "echo 'Volume: 0.40'", "dms": "echo dark", "hyprctl": """[ "$1" = -j ] && echo '{"id": 2, "name": "1 mail"}'""", "gtk-launch": "", "brightnessctl": "echo 50",
         "wallpick": """[ "$1" = list ] && printf 'cur\\t/b\\nfav\\tx\\nstill\\t/a\\t\\nvideo\\t/b\\t\\n'"""}
for n, body in FAKES.items():
    (tmp / n).write_text(f'#!/bin/sh\necho "{n} $*" >> {log}\n{body}\ntrue\n'); (tmp / n).chmod(0o755)
(tmp / "yotland").mkdir(); (tmp / "yotland/ask.key").write_text("made-up\n"); (tmp / "model").write_text("some-model\n")
(tmp / "applications").mkdir(); (tmp / "applications/linear.desktop").write_text("[Desktop Entry]\nName=Linear\nExec=x\n")
env = {**os.environ, "PATH": f"{tmp}:{os.environ['PATH']}", "YOTLAND_ASK_URL": f"http://127.0.0.1:{srv.server_port}", "XDG_CONFIG_HOME": str(tmp), "YOTLAND_ASK_MODEL_FILE": str(tmp / "model"), "XDG_DATA_HOME": str(tmp), "XDG_DATA_DIRS": ""}


def ask(how, *talk, reply=()):
    replies[:] = reply; asked.clear(); log.write_text("")
    lines = "\n".join(json.dumps({"role": "assistant" if i % 2 else "user", "text": t}) for i, t in enumerate(talk))
    p = subprocess.run([sys.executable, ASK, how], input=lines, env=env, capture_output=True, text=True, timeout=20)
    assert not p.stderr, p.stderr
    return [json.loads(l) for l in p.stdout.splitlines()], log.read_text().split("\n")[:-1]


text = lambda t: {"stop_reason": "end_turn", "content": [{"type": "text", "text": t}]}
use = lambda *calls: {"stop_reason": "tool_use", "content": [{"type": "thinking", "thinking": "", "signature": "s"}, *({"type": "tool_use", "id": f"t{i}", "name": n, "input": v} for i, (n, v) in enumerate(calls))]}

# plain requests: said back while typing, done on Enter, no model either way
for q, would, ran in [("Yotty, cue the music", "Play the music", "playerctl play"), ("Yachty, Q the music.", "Play the music", "playerctl play"), ("pause the music please", "Pause the music", "playerctl pause"),
                      ("Hey Yotland, could you please set the volume to 30%", "Volume 30%", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 30%"),
                      ("name this workspace web", "Name this workspace web", 'hyprctl dispatch hl.dsp.workspace.rename({ workspace = 2, name = "web" })'),
                      ("switch to light mode", "Light mode", "dms ipc call theme light"), ("light mode", "Light mode", "dms ipc call theme light"), ("start the music", "Play the music", "playerctl play"),
                      ("next wallpaper", "Another wallpaper", "wallpick next"), ("do not disturb", "Do not disturb", "dms ipc call notifications enableDoNotDisturbIndefinitely")]:
    out, did = ask("plain", q); assert out == [{"would": would}] and not did and not asked, (q, out, did)
    out, did = ask("look", q); assert out == [{"would": would}] and not did and not asked, (q, out, did)
    out, did = ask("do", q); assert ran in did and out[0]["did"] and not asked, (q, out, did)
assert ask("do", "set the volume to 30")[0][0]["undo"] == ["volume", {"percent": 40}]
# the wallpaper before: the one before it in wallpick's own list
p = subprocess.run([sys.executable, ASK, "undo", "wallpaper", '{"which": "previous"}'], env=env, capture_output=True, text=True); assert "wallpick /a" in log.read_text(), (p, log.read_text())
# plain asks nobody, and without a model the plain ones still work
assert ask("plain", "how far is the moon") == ([{"would": ""}], []) and not asked
(tmp / "model").rename(tmp / "off"); assert ask("do", "light mode")[0][0]["did"] == "Light mode" and "yotland.ask.model" in ask("do", "how far is the moon")[0][0]["text"] and not asked; (tmp / "off").rename(tmp / "model")
# not plain: a question about music is a question
for q in ("why does music make us cry", "set the volume to 900", "name this workspace web and delete my files"):
    out, did = ask("look", q, reply=[text("Because.")]); assert out == [{"text": "Because."}] and not did and "tools" not in asked[0], (q, out)
# the model acts, two things at once, and gets both results back in one message with its own words unchanged
out, did = ask("do", "calm this place down a bit", reply=[use(("volume", {"percent": 20}), ("quiet", {"on": True})), text("Quieter now.")])
assert [k for o in out for k in o if k != "undo"] == ["did", "did", "text"], out
assert asked[1]["messages"][1]["content"][0]["type"] == "thinking" and [b["tool_use_id"] for b in asked[1]["messages"][2]["content"]] == ["t0", "t1"]
# a draft is shown, nothing is sent
out, did = ask("do", "tell Maya I am late", reply=[use(("draft_message", {"app": "WhatsApp", "to": "Maya", "text": "Running late"})), text("Written.")])
assert out[0] == {"draft": "Running late", "to": "Maya", "app": "WhatsApp"} and not did
# what does not fit never runs: wrong input, unknown action, or while typing
for how, call in [("do", ("volume", {"percent": 400})), ("do", ("volume", {"percent": True})), ("do", ("music", {"do": "rm"})), ("do", ("shell", {"cmd": "ls"})), ("look", ("music", {"do": "play"}))]:
    out, did = ask(how, "do something odd", reply=[use(call), text("No.")])
    assert not did and out == [{"text": "No."}] and asked[1]["messages"][2]["content"][0]["is_error"], (call, out, did)
# no way out of the quotes
out, did = ask("do", "odd name now", reply=[use(("workspace_name", {"name": 'a" }) os.execute("x'})), text("ok")])
assert any('rename' in l for l in did) and not any('\\' in l for l in did), did
assert all(l.count('"') == 2 for l in did if "rename" in l), did
# the talk goes on; programs; refusal; endless loops stop
ask("do", "what is glass", "A solid.", "and why green", reply=[text("Iron.")]); assert [m["role"] for m in asked[0]["messages"]] == ["user", "assistant", "user"]
out, did = ask("do", "get linear up on screen", reply=[use(("open_app", {"name": "linear"})), text("There.")]); assert out[0] == {"did": "Opened Linear"}
assert ask("do", "x y z", reply=[{"stop_reason": "refusal", "content": []}])[0] == [{"text": "Claude will not answer this one."}]
assert "too many" in ask("do", "loop for ever", reply=[use(("music", {"do": "next"}))] * 9)[0][-1]["text"]
print("ask: ok")
