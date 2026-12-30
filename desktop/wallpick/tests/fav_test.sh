#!/usr/bin/env bash
# fav_test.sh <share/wallpick> · favourites, in a throwaway home. Nothing is started: quickshell is a stand-in, pictures need no player
set -euo pipefail
T=$(mktemp -d); trap 'rm -rf "${T:?}"' EXIT
export HOME=$T XDG_RUNTIME_DIR=$T/run PATH=$T/bin:$PATH
unset XDG_CONFIG_HOME XDG_STATE_HOME XDG_CACHE_HOME HYPRLAND_INSTANCE_SIGNATURE
W=$T/Pictures/Wallpapers; mkdir -p "$W" "$T/run" "$T/bin"
printf '#!%s\nexit 0\n' "$BASH" > "$T/bin/quickshell"; chmod +x "$T/bin/quickshell"
touch "$W/a b.jpg" "$W/hills.png" "$W/sea.webp"
w=$1/bin/wallpick favs=$T/.local/state/wallpick/favourites
eq() { [ "$1" = "$2" ] || { echo "fav_test: got '$1', want '$2'" >&2; exit 1; }; }
stars() { "$w" list | sed -n 's/^fav\t//p' | paste -sd,; }

eq "$(stars)" ""
"$w" fav "$W/sea.webp" >/dev/null; "$w" fav "$W/a b.jpg" >/dev/null; eq "$(stars)" "sea.webp,a b.jpg"  # in the order they were starred
eq "$("$w" next fav)" "wallpick: a b.jpg"; eq "$("$w" next fav)" "wallpick: sea.webp"; eq "$("$w" next fav)" "wallpick: a b.jpg"
"$w" fav >/dev/null; eq "$(stars)" "sea.webp"                              # no file = the one on screen
if "$w" fav "$W/none.png" 2>/dev/null; then exit 1; fi; eq "$(stars)" "sea.webp"
"$w" fav "$W/sea.webp" >/dev/null; eq "$(cat "$favs")" ""; eq "$("$w" next fav)" "wallpick: hills.png"  # none left: simply the next one
echo /nix/store/old/shaders/tide.glsl > "$T/.local/state/wallpick/current"; rm "$T/run/wallpick/playing"
eq "$("$w" list | sed -n '1p' | cut -f2)" "$1/shaders/tide.glsl"               # a bundled one, after an update moved it
[ -z "$("$w" list | grep ^group)" ]                                            # no groups.txt = no groups; it may lie beside the folder too
printf '# note\nstray\n[Nature]\n  hills \na b\n\n[Far away]\n' > "$W/../groups.txt"; eq "$("$w" list | grep ^group | tr '\t\n' ',;')" "group,Nature,hills,a b;group,Far away;"
if command -v ffmpeg >/dev/null; then # rough colours
  for c in 7799dd:blue dd88aa:pink 88aa66:green 999999:grey; do ffmpeg -nostdin -loglevel error -y -f lavfi -i "color=0x${c%:*}:s=64x40" -frames:v 1 "$W/${c#*:}.png"; done
  mkdir "$W/src"; cp "$W/blue.png" "$W/src/original.png"; "$w" thumbs 2>/dev/null || true
  for c in blue pink green grey; do eq "$("$w" list | grep "/$c.png" | cut -f5 | cut -d' ' -f1)" "$c"; done
  [ -z "$("$w" list | grep original)" ]                                        # originals kept in src/ stay out
fi
echo "favourites: ok"
