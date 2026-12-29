#!/usr/bin/env python3
"""yot-todo and ask against a stand-in for Linear and Anthropic on 127.0.0.1. No real service is asked, no key is real."""
import datetime, json, os, subprocess, sys, tempfile, threading
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

BIN, HOME = Path(__file__).resolve().parents[1], Path(tempfile.mkdtemp())
CONF, OUT = HOME / ".config/yotland", HOME / ".local/state/yotland/todo.json"
CONF.mkdir(parents=True)
got, reply = [], {}
day = lambda n: str(datetime.date.today() + datetime.timedelta(days=n))
task = lambda title, prio=0, kind="unstarted", state="Todo", due=None: {"title": title, "url": "https://linear.app/x", "priority": prio, "sortOrder": 1, "prioritySortOrder": prio,
                                                                       "dueDate": due, "state": {"name": state, "type": kind}, "project": None}


class Service(BaseHTTPRequestHandler):
    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        got.append((self.path, dict(self.headers), body))
        code, data = reply["f"](body, self.headers)
        self.send_response(code), self.end_headers(), self.wfile.write(json.dumps(data).encode())

    def log_message(self, *_): pass


srv = HTTPServer(("127.0.0.1", 0), Service); threading.Thread(target=srv.serve_forever, daemon=True).start()
url = f"http://127.0.0.1:{srv.server_port}"
env = {"HOME": str(HOME), "PATH": os.environ["PATH"], "YOTLAND_LINEAR_URL": url + "/graphql", "YOTLAND_ASK_URL": url, "YOTLAND_ASK_MODEL_FILE": str(HOME / "model")}
n = 0


def run(name, *args, **more):
    r = subprocess.run([sys.executable, "-B", BIN / name, *args], env={**env, **more}, capture_output=True, text=True)
    assert "Traceback" not in r.stderr, r.stderr
    return r


def ok(what, true, seen=""):
    global n
    n += 1
    if not true: sys.exit(f"FAILED: {what}\n{seen}")


# ---- to-dos
todo = lambda: json.loads(OUT.read_text())
names = lambda part: [t["t"] for t in todo()[part]]
run("yot-todo"); ok("no key: a line says where it goes, nobody is asked", "linear.key" in names("now")[0] and not got, todo())
(CONF / "linear.key").write_text("made-up\n"); reply["f"] = lambda b, h: (401, {})
run("yot-todo"); ok("wrong key: said plainly", "did not take the key" in names("now")[0], todo())
issues = [task("Later"), task("Started", kind="started"), task("Urgent", 1), task("High", 2), task("Overdue", due=day(-1)), task("Soon", due=day(2)), task("Named", state="Next")]
home = []
reply["f"] = lambda b, h: (200, {"data": {"home": {"nodes": home}, "viewer": {"assignedIssues": {"nodes": issues}}}})
run("yot-todo"); ok("now", names("now") == ["Started", "Overdue", "Urgent"], todo()); ok("next", set(names("next")) == {"High", "Soon", "Named"}, todo()); ok("later", names("later") == ["Later"])
ok("the key goes along, and it only reads", got[-1][1]["Authorization"] == "made-up" and "mutation" not in got[-1][2]["query"])
ok("the list is private", OUT.stat().st_mode & 0o77 == 0)
home[:] = [task("By hand", 2), task("First", 1)]; run("yot-todo"); ok("the label home: only those", (names("now"), names("next")) == (["First"], ["By hand"]), todo()); home[:] = []; run("yot-todo")
was = todo(); r = run("yot-todo", YOTLAND_LINEAR_URL="http://127.0.0.1:9/"); ok("no network: the old list stays", r.returncode == 1 and todo() == was)
run("yot-todo", "off"); before = len(got); run("yot-todo"); ok("off: empty, and nobody is asked", todo() == {} and len(got) == before)
run("yot-todo", "on"); ok("on again", names("now")[0] == "Started")

# ---- answers
got.clear(); say = lambda text: (200, {"content": [{"type": "thinking", "thinking": ""}, {"type": "text", "text": text}]})
ask = lambda q="how far is the moon": run("ask", q).stdout.strip()
ok("off: says how to turn it on", "yotland.ask.model" in ask()); (HOME / "model").write_text("some-model\n")
ok("no key: says where it goes, nothing is sent", "ask.key" in ask() and not got, got); (CONF / "ask.key").write_text("made-up\n")
reply["f"] = lambda b, h: say("About 384,000 km."); ok("an answer", ask() == "About 384,000 km.")
path, head, body = got[-1]; ok("model, key, question", (path, body["model"], body["messages"][0]["content"]) == ("/v1/messages", "some-model", "how far is the moon") and "made-up" in head.values(), got[-1])
reply["f"] = lambda b, h: (400, {"error": {"message": "effort"}}) if "output_config" in b else say("Yes."); ok("a model without the effort setting", ask() == "Yes.")
for code, word in {401: "key was not accepted", 404: "no model called some-model", 429: "Too many", 529: "No answer: busy"}.items():
    reply["f"] = lambda b, h: (code, {"error": {"message": "busy"}}); ok(f"error {code}", word in ask(), ask())
ok("no network", "No connection" in run("ask", "how far is it", YOTLAND_ASK_URL="http://127.0.0.1:9").stdout)
print(f"{n} checks ok")
