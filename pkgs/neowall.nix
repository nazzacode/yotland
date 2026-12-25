# neowall draws Shadertoy-style shaders as a wallpaper. Patched: bottom layer (stock = background, hidden under the
# shell's own wallpaper) and buffer scale capped at $NEOWALL_MAX_SCALE (default 1; integrated GPUs cannot afford 4K).
{ neowall }:
neowall.overrideAttrs (o: {
  postPatch = (o.postPatch or "") + ''
    substituteInPlace src/compositor/backends/wayland/wayland_core.c \
      --replace-fail '.layer = COMPOSITOR_LAYER_BACKGROUND' '.layer = COMPOSITOR_LAYER_BOTTOM' \
      --replace-fail '#include "tearing-control-v1-client-protocol.h"' '#include "tearing-control-v1-client-protocol.h"
static int max_scale(int s) { const char *e = getenv("NEOWALL_MAX_SCALE"); int m = e ? atoi(e) : 1; if (m < 1) m = 1; return s < m ? s : m; }' \
      --replace-fail 'output->scale = new_scale;' 'output->scale = max_scale(new_scale);' \
      --replace-fail 'compositor_surface_set_scale(output->compositor_surface, new_scale);' 'compositor_surface_set_scale(output->compositor_surface, max_scale(new_scale));'
  '';
})
