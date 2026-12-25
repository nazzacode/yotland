# shader-cost <file.glsl> [W H]: GPU ms per frame for a Shadertoy mainImage, measured at 320×180, scaled to W×H
# (default 3072×1728 = 4K @ 1.25, neowall buffer scale 1). Tiny probe size: a heavy shader can't hang the GPU
# while being measured. Prints one integer (ms); exit 1 if it won't compile.
import struct, sys, time
import moderngl

PW, PH = 320, 180
W, H = (int(sys.argv[2]), int(sys.argv[3])) if len(sys.argv) > 3 else (3072, 1728)
VS = "#version 330\nin vec2 p; void main() { gl_Position = vec4(p, 0, 1); }"
PRELUDE = ("#version 330\nuniform vec3 iResolution; uniform float iTime; uniform int iFrame; uniform vec4 iMouse;\n"
           "uniform float iTimeDelta; uniform vec4 iDate; out vec4 outColor_;\n")

ctx = moderngl.create_standalone_context(backend="egl")
ctx.simple_framebuffer((PW, PH)).use()
try:
    prog = ctx.program(vertex_shader=VS, fragment_shader=PRELUDE + open(sys.argv[1]).read()
                       + "\nvoid main() { vec4 c; mainImage(c, gl_FragCoord.xy); outColor_ = c; }")
except moderngl.Error as e:
    sys.exit(f"shader-cost: {e}")
set_ = lambda k, v: k in prog and setattr(prog[k], "value", v)
set_("iResolution", (PW, PH, 1))
vao = ctx.simple_vertex_array(prog, ctx.buffer(struct.pack("8f", -1, -1, 1, -1, -1, 1, 1, 1)), "p")

def frames(n):
    for i in range(n):
        set_("iTime", 60 + i * 0.05)
        vao.render(moderngl.TRIANGLE_STRIP)
    ctx.finish()

frames(1)  # warm-up: shader compile/upload
t, n = time.perf_counter(), 20
frames(n)
print(round((time.perf_counter() - t) / n * 1000 * W * H / (PW * PH)))
