walls=${YOTLAND_WALLPAPERS:-$HOME/Pictures/wallpapers} # yotland.wallpaper.dir
dir=$walls/live
shaders=${YOTLAND_DIR:-/etc/yotland/root}/shaders # Shadertoy-style .glsl, tracked in shaders
pics=$walls/static # stills: anything you drop in
state=${XDG_STATE_HOME:-$HOME/.local/state}/livewall
arg=${1:-}
speeds=$state.speeds # "<basename> <rate>" per clip; default 1 (videos baked slow, see bake), shaders slow by design
src=$dir/src # originals once baked (not scanned: maxdepth 1)
cur=$(cat "$state" 2>/dev/null || true)
is_shader() { [[ $1 == *.glsl ]]; }
is_image() { [[ $1 == *.png || $1 == *.jpg ]]; }
speed_of() { local d=${2:-1}; awk -v n="$(basename "$1")" -v d="$d" '$1 == n { r = $2 } END { print r ? r : d }' "$speeds" 2>/dev/null || echo "$d"; }
mapfile -t all < <(set +e; { find "$dir" -maxdepth 1 -type f \( -name '*.mp4' -o -name '*.webm' -o -name '*.mkv' -o -name '*.mov' \) | sort
  find -L "$shaders" -maxdepth 1 -type f -name '*.glsl' | sort
  find -L "$pics" -maxdepth 1 -type f \( -name '*.png' -o -name '*.jpg' \) | sort; } 2>/dev/null)
[ ${#all[@]} -eq 0 ] && { echo "no wallpapers in $dir, $shaders or $pics"; exit 1; }

pick() { # next after current, wrapping
  for i in "${!all[@]}"; do [ "${all[$i]}" = "$cur" ] && { echo "${all[$(((i + 1) % ${#all[@]}))]}"; return; }; done
  echo "${all[0]}"
}

still() { # shader → png: wrap mainImage in a Shadertoy prelude, render one frame (t=60s) headless
  local frag=${2%.png}.frag
  { printf '#version 130\nuniform vec2 u_resolution;\nuniform float u_time;\n#define iResolution vec3(u_resolution, 1.0)\n#define iTime (u_time + 60.0)\n'
    cat "$1"; printf '\nvoid main() { mainImage(gl_FragColor, gl_FragCoord.xy); }\n'; } > "$frag"
  TERM=xterm glslViewer "$frag" --headless --noncurses -w "${3:-960}" -h "${4:-540}" -E "screenshot,$2" >/dev/null 2>&1 || true
}

cache=${XDG_CACHE_HOME:-$HOME/.cache}/livewall
render() { # render <src> <dst> <ffmpeg args…>: skip if dst is newer than src; write to a temp file, then mv (wallpick never reads half a file)
  local src=$1 dst=$2 tmp; shift 2
  [ "$dst" -nt "$src" ] && return 0
  tmp=${dst%.*}.part.${dst##*.}
  if nice -n 19 ffmpeg -loglevel error -y "$@" "$tmp"; then mv "$tmp" "$dst"; else rm -f "$tmp"; fi
}
fit=scale=960:600:force_original_aspect_ratio=increase,crop=960:600 # thumbs: exact 16:10 = wallpick card (reflection slices rows)
thumbs() { # thumbnails → ~/.cache/livewall/<name>.jpg, 960×600 (first frame / shader still / image): jpg decodes ~10× faster than png, then
  # video previews → <name>.strip.jpg: 4 s at 10 fps as an 8×5 grid of 480×270 frames, played by wallpick (AnimatedSprite)
  mkdir -p "$cache"
  local f jpg
  for f in "${all[@]}"; do
    jpg=$cache/$(basename "$f").jpg
    if is_image "$f"; then render "$f" "$jpg" -i "$f" -vf "$fit" -q:v 3
    elif is_shader "$f"; then [ "$jpg" -nt "$f" ] || { still "$f" "$jpg.png" && render "$jpg.png" "$jpg" -i "$jpg.png" -vf "$fit" -q:v 3; rm -f "$jpg.png"; }
    else render "$f" "$jpg" -ss 1 -i "$f" -frames:v 1 -vf "$fit" -q:v 3; fi
  done
  for f in "${all[@]}"; do # second pass: thumbs first, so the shelf fills before the slow part
    is_shader "$f" || is_image "$f" && continue
    render "$f" "$cache/$(basename "$f").strip.jpg" -ss 3 -t 4 -i "$f" -an -frames:v 1 -q:v 5 \
      -vf "fps=10,scale=480:270:force_original_aspect_ratio=increase,crop=480:270,tile=8x5"
  done
}

kind() { if is_shader "$1"; then echo shader; elif is_image "$1"; then echo still; else echo video; fi; }
list() { # wallpick data: header "cur<TAB><file><TAB><frozen 0|1>", then "<kind><TAB><file><TAB>[<thumb>]<TAB>[<strip>]" per wallpaper
  # (thumb/strip only once rendered: output changes after `thumbs`, so wallpick rebuilds instead of keeping failed Images)
  printf 'cur\t%s\t%s\n' "$cur" "$([ -f "$frozen" ] && echo 1 || echo 0)"
  local f b
  for f in "${all[@]}"; do
    b=$cache/$(basename "$f")
    printf '%s\t%s\t%s\t%s\n' "$(kind "$f")" "$f" "$([ -f "$b.jpg" ] && echo "$b.jpg")" "$([ -f "$b.strip.jpg" ] && echo "$b.strip.jpg")"
  done
}

fps() { ffprobe -v error -select_streams v:0 -show_entries stream=avg_frame_rate -of csv=p=0 "$1" | awk -F/ '{ print int($1 / ($2 ? $2 : 1) + 0.5) }'; }
height() { ffprobe -v error -select_streams v:0 -show_entries stream=height -of csv=p=0 "$1"; }
bake() { # raw clips → <name>.mp4 the iGPU can afford: speed baked in (default 0.5, per-clip from $speeds), 60fps of real
  # frames (no mpv interpolation), 1440p 8-bit HEVC. Originals (4K 10-bit 240fps) pegged the iGPU at 100%.
  local f n out part rate
  mkdir -p "$src"
  for f in "$cur" "${all[@]}"; do # current clip first
    [ -f "$f" ] || continue
    is_shader "$f" || is_image "$f" && continue
    [ "$(fps "$f")" -le 61 ] && [ "$(height "$f")" -le 1440 ] && continue # already cheap
    n=$(basename "$f"); out=$dir/${n%.*}.mp4; part=$dir/.${n%.*}.part
    rate=$(speed_of "$f" 0.5)
    echo "bake: $n (speed $rate)"
    nice -n 19 ffmpeg -v error -stats -y -i "$f" -an -map_metadata -1 \
      -vf "setpts=PTS/$rate,fps=60,scale=-2:1440:flags=lanczos,format=yuv420p" \
      -c:v libx265 -preset fast -crf 22 -x265-params log-level=error -tag:v hvc1 -movflags +faststart -f mp4 "$part" || { rm -f "$part"; continue; }
    mv "$f" "$src/" && mv "$part" "$out"
    [ -f "$speeds" ] && { grep -v "^$n " "$speeds" > "$speeds.tmp" || true; mv "$speeds.tmp" "$speeds"; }
    [ "$cur" = "$f" ] && echo "$out" > "$state" # next start picks the baked clip
  done
}

pat='\.?(mpvpaper|neowall)(-wrap.*)?' # comm names, maybe nix-wrapped (".mpvpaper-wrapp"); never -f: could match any shell mentioning them
procs() { pgrep -x "$pat"; } 2>/dev/null
ac() { # on mains, or no mains supply at all (desktop)
  local m=0 f
  for f in /sys/class/power_supply/*; do
    [ "$(cat "$f/type" 2>/dev/null)" = Mains ] || continue
    m=1; [ "$(cat "$f/online" 2>/dev/null)" = 1 ] && return 0
  done
  [ $m = 0 ]
}
sig() { procs | xargs -r kill "-$1" 2>/dev/null || true; } # STOP freezes the last frame at ~zero cost; CONT resumes
frozen=$state.frozen # `livewall freeze`: hold the current frame until unfrozen (survives restarts)
moving() { [ ! -f "$frozen" ] && ac; }
apply() { if moving; then sig CONT; else sig STOP; fi; } # animate on AC unless frozen, freeze on battery (covered-pause reverted: froze behind any window)
watch() { # single instance: re-apply on power_supply udev events, Hyprland window/workspace events, and every 60s
  exec 9>"$state.watch.lock"; flock -n 9 || exit 0
  local sock=$XDG_RUNTIME_DIR/hypr/${HYPRLAND_INSTANCE_SIGNATURE:-}/.socket2.sock l
  "$0" apply # via $0 (profile symlink): a rebuild's new logic applies without restarting this long-lived watcher
  { udevadm monitor --udev --subsystem-match=power_supply & socat -u UNIX-CONNECT:"$sock" - & wait; } 2>/dev/null | while :; do
    read -r -t 60 l || [ $? -gt 128 ] || { l=; sleep 60; } # timeout → poll; EOF (both gone) → plain polling
    case $l in # monitor back from sleep (HDMI reconnect): neowall lost its layer surface and never remaps → relaunch
      monitoradded\>\>*) sleep 2; "$0" >/dev/null 2>&1 ;;
      workspace\>\>* | openwindow* | closewindow* | movewindow\>\>* | activespecial\>\>* | focusedmon* | *power_supply* | "") "$0" apply ;; esac
  done
}

reblur() { # Hyprland caches the wallpaper blur (new_optimizations) and misses layer swaps: windows kept blurring the old
  # wallpaper. Toggling the option drops the cache; delayed past DMS's fade / the old layer's retire.
  { sleep "${1:-2}"; for v in false true; do hyprctl eval "hl.config({ decoration = { blur = { new_optimizations = $v } } })"; done; } >/dev/null 2>&1 &
}

stop() { # mpvpaper can ignore TERM (seen when paused); escalate. CONT first: stopped procs can't handle TERM
  sig CONT
  pkill -x "$pat" || true
  sleep 0.5
  pkill -9 -x "$pat" || true
}

case $arg in
  pick) exec wallpick ;; # glass shelf (wallpick, Quickshell), calls back `livewall <file>`
  thumbs) thumbs; exit 0 ;;
  list) list; exit 0 ;;
  freeze) # livewall freeze [on|off|toggle]
    case ${2:-toggle} in on) touch "$frozen" ;; off) rm -f "$frozen" ;; *) if [ -f "$frozen" ]; then rm -f "$frozen"; else touch "$frozen"; fi ;; esac
    apply; exit 0 ;;
  bake) bake; exit 0 ;;
  "") def=${YOTLAND_WALLPAPER:-$shaders/aurora.glsl}; [ -f "$def" ] || def=${all[0]}; file=${cur:-$def}; [ -f "$file" ] || file=$def ;;
  next) file=$(pick) ;;
  off) stop; reblur 0; exit 0 ;;
  watch) watch; exit 0 ;;
  apply) apply; exit 0 ;;
  pause) sig STOP; exit 0 ;;
  resume) sig CONT; exit 0 ;;
  speed) # livewall speed <rate>: set + remember rate for the current clip
    file=$cur; n=$(basename "$file")
    touch "$speeds"; { grep -v "^$n " "$speeds" || true; echo "$n ${2:?rate}"; } > "$speeds.tmp" && mv "$speeds.tmp" "$speeds" ;;
  *) file=$(realpath -s "$arg") ;;
esac

mkdir -p "$(dirname "$state")"
is_shader "$file" || echo "$file" > "$state" # shaders persist once they've survived 30 s (below): a GPU-hanging one must not re-crash the next login
speed=${LIVEWALL_SPEED:-$(speed_of "$file")}
mapfile -t old < <(procs) # retire after the new one is up: no flash of the bare background, no 0.5 s stop wait
retire() { [ ${#old[@]} -gt 0 ] || return 0; kill -CONT "${old[@]}"; kill "${old[@]}"; sleep 0.5; kill -9 "${old[@]}"; } 2>/dev/null
is_image "$file" && { dms ipc call wallpaper set "$file" >/dev/null; retire; reblur; echo "livewall: $(basename "$file") (static)"; exit 0; }
# both on the bottom layer: above DMS's static wallpaper (background), below windows.
# PRIME laptop: shaders + clips render on the dGPU (compositor stays on the iGPU, a heavy frame can't starve it);
# libmpv only finds libcuda (nvdec) via the driver dir.
gpu=() hw=auto; command -v nvidia-offload >/dev/null && { gpu=(env LD_LIBRARY_PATH=/run/opengl-driver/lib NEOWALL_MAX_SCALE=2 nvidia-offload); hw=nvdec; } # dGPU affords native 4K
cost() { # cached GPU ms/frame at full res (shader-cost, on the GPU neowall will use); recomputed when the shader changes
  local c; c=$cache/$(basename "$1").cost; mkdir -p "$cache"
  [ "$c" -nt "$1" ] || "${gpu[@]}" shader-cost "$1" > "$c" 2>/dev/null || echo 9999 > "$c"; cat "$c"
}
# A small iGPU can't preempt a long draw: a slow neowall frame starves Hyprland's own job → ring
# timeout → GPU reset → Hyprland asserts → safe mode
if is_shader "$file" && ms=$(cost "$file") && [ "$ms" -gt "${LIVEWALL_MAX_MS:-40}" ]; then
  echo "livewall: $(basename "$file") refused: ~${ms} ms/frame > ${LIVEWALL_MAX_MS:-40} ms budget (would hang the GPU)" >&2
  png=$cache/$(basename "$file" .glsl).still.png
  [ "$png" -nt "$file" ] || still "$file" "$png" 1920 1080
  if [ -s "$png" ]; then # at login the shell may still be starting, and says yes before it listens
    for _ in $(seq 30); do
      dms ipc call wallpaper set "$png" >/dev/null 2>&1 || true
      [ "$(dms ipc call wallpaper get 2>/dev/null)" = "$png" ] && break
      sleep 1
    done
    retire; reblur; echo "livewall: showing one frame of it"
  fi
  [ -z "$arg" ] || notify-send -a livewall "Too heavy to animate" "$(basename "$file"): ~${ms} ms a frame. Showing one frame of it." 2>/dev/null || true
  exit 0
fi
if is_shader "$file"; then # neowall renders continuously (no occlusion pause) → low frame cap; slow drift hides it
  printf 'default {\n  shader %s\n  shader_speed %s\n  shader_fps %s\n}\n' "$file" "$speed" "${LIVEWALL_FPS:-20}" > "$state.vibe"
  # neowall is single-instance per $XDG_RUNTIME_DIR (pid file): a 2nd one exits at once, so shader → shader would kill
  # the old and leave nothing. Own runtime dir per launch (socket by absolute path) → both run while the new one maps.
  nw=$XDG_RUNTIME_DIR/livewall/nw-$$; mkdir -p "$nw"; find "$XDG_RUNTIME_DIR/livewall" -mindepth 1 -maxdepth 1 -mmin +1 ! -name "nw-$$" -exec rm -rf {} + 2>/dev/null || true
  sock=$XDG_RUNTIME_DIR/${WAYLAND_DISPLAY:-wayland-1}
  # log kept (minus per-frame chatter) to diagnose shaders that stall after a while
  XDG_RUNTIME_DIR=$nw WAYLAND_DISPLAY=$sock setsid "${gpu[@]}" neowall -f -c "$state.vibe" \
    > >(grep --line-buffered -vE 'FPS \[|Buffer swap|render frame|efficiency|rate:|speedup|Frame time' > "$cache/neowall.log") 2>&1 &
  pid=$!; { sleep 30; kill -0 "$pid" && echo "$file" > "$state"; } >/dev/null 2>&1 & # ring hang → Hyprland dies → neowall dies → not kept
else # clips are baked to 60fps (livewall bake): no interpolation, profile=fast (mpv GFX 63→24%). -p pauses when fully covered.
  setsid "${gpu[@]}" mpvpaper -l bottom -p -o "no-audio loop hwdec=$hw panscan=1.0 speed=$speed video-sync=display-resample profile=fast" '*' "$file" >/dev/null 2>&1 &
fi
{ sleep 0.6; retire; } & reblur # new layer maps above the old (same layer, newer on top), then the old one goes
moving || { sleep 3; sig STOP; } >/dev/null 2>&1 & # frozen / on battery: let the first frame land, then freeze
echo "livewall: $(basename "$file")"
