"""a made-up mouse (wlr virtual pointer, spoken by hand). Reads lines from stdin: `x y` = go there, `x y left|right|middle` = and press, `x y down|up` = hold, let go. Sizes: argv = width height"""
import os, socket, struct, sys, time

W, H = map(int, sys.argv[1:3])
s = socket.socket(socket.AF_UNIX); s.connect(os.path.join(os.environ["XDG_RUNTIME_DIR"], os.environ["WAYLAND_DISPLAY"]))
text = lambda t: struct.pack("I", len(t) + 1) + t.encode() + b"\0" * (4 - len(t) % 4)
send = lambda obj, op, body=b"": s.sendall(struct.pack("IHH", obj, op, 8 + len(body)) + body)
now = lambda: int(time.monotonic() * 1000) & 0xFFFFFFFF

send(1, 1, struct.pack("I", 2)); send(1, 0, struct.pack("I", 3))  # registry = 2, sync = 3
seen, buf, done = {}, b"", False
while not done:
    buf += s.recv(65536)
    while len(buf) >= 8 and len(buf) >= (size := struct.unpack_from("H", buf, 6)[0]):
        obj, op = struct.unpack_from("IH", buf); body, buf = buf[8:size], buf[size:]
        if obj == 2 and op == 0:
            name, n = struct.unpack_from("II", body); seen[body[8:8 + n - 1].decode()] = name
        done = done or obj == 3
kind = "zwlr_virtual_pointer_manager_v1"
send(2, 0, struct.pack("I", seen[kind]) + text(kind) + struct.pack("II", 1, 4))
send(4, 0, struct.pack("II", 0, 5))  # pointer = 5
frame = lambda: send(5, 4)
for line in sys.stdin:
    x, y, *press = line.split()
    send(5, 1, struct.pack("IIIII", now(), int(x), int(y), W, H)); frame()
    if press and press[0] in ("down", "up"): send(5, 2, struct.pack("III", now(), 0x110, int(press[0] == "down"))); frame(); continue
    for down in (1, 0) if press else ():
        time.sleep(0.06); send(5, 2, struct.pack("III", now(), {"right": 0x111, "middle": 0x112}.get(press[0], 0x110), down)); frame()
