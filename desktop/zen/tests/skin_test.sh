#!/usr/bin/env bash
# zen-skin on a throwaway home with a made-up Zen: what it writes, that it keeps what was yours, and that `off` takes all of it back
set -eu
bin=$(realpath "$(dirname "$0")/../../bin"); T=$(mktemp -d); trap 'chmod -R u+w "$T"; rm -rf "$T"' EXIT
unset XDG_RUNTIME_DIR HYPRLAND_INSTANCE_SIGNATURE XDG_CONFIG_HOME XDG_CACHE_HOME; export HOME=$T XDG_DATA_HOME=$T/.local/share XDG_STATE_HOME=$T/.local/state
root=$T/.var/app/app.zen_browser.zen/.zen app=$XDG_DATA_HOME/flatpak/app/app.zen_browser.zen/current/active/files/zen p=$root/one
n=0; ok() { n=$((n + 1)); eval "$2" || { echo "FAILED: $1" >&2; exit 1; }; }
skin() { bash "$bin/zen-skin" "$@" > "$T/said" 2>&1 || { cat "$T/said"; exit 1; }; }

skin; ok "no Zen: says so, writes nothing" 'grep -q "no Zen profile" "$T/said" && [ ! -e "$T/.var" ] && [ ! -e "$XDG_DATA_HOME/flatpak" ]'
mkdir -p "$app/defaults/pref" "$app/distribution" "$p/chrome"
printf '[Install1]\nDefault=one\n\n[Profile0]\nPath=other\n' > "$root/profiles.ini"
printf '#mine { color: red }\n' > "$p/chrome/userChrome.css"; printf 'user_pref("my.pref", 1);\n' > "$p/user.js"
cp -r "$p" "$T/was"
skin
ok "the look comes first, yours after it" '[ "$(sed -n 1p "$p/chrome/userChrome.css")" = "@import url(\"yotland-chrome.css\");" ] && grep -q "#mine" "$p/chrome/userChrome.css"'
ok "settings: our block, then yours" 'grep -q allow_transparent_browser "$p/user.js" && [ "$(tail -1 "$p/user.js")" = "user_pref(\"my.pref\", 1);" ]'
ok "the tint is there" 'grep -q navigator-toolbox "$p/chrome/yotland-glass.css" && [ -s "$p/chrome/yotland-page-glass.css" ]'
ok "beside the program" 'cmp -s "$bin/../zen/config.js" "$app/config.js" && [ -s "$app/defaults/pref/autoconfig.js" ] && grep -q releases/latest "$app/distribution/policies.json"'
sum() { (cd "$T" && find .var .local/share -type f -exec sha256sum {} + | sort); }
a=$(sum); skin; ok "twice = once" '[ "$a" = "$(sum)" ]'
rm "$app/config.js"; skin; ok "after an update of Zen: back again" '[ -s "$app/config.js" ]'
skin off; ok "off: the profile as it was" 'diff -r "$T/was" "$p"'
ok "off: nothing of ours beside the program" '[ -z "$(find "$app" -type f)" ]'
echo '{"policies": {"DisableTelemetry": true, "x": "transparent-zen@nazzacode"}}' > "$T/with"; YOTLAND_ZEN_POLICIES=$T/with skin
ok "ours and yours together, if there are any" 'cmp -s "$T/with" "$app/distribution/policies.json"'
skin off
echo '{"policies": {"DisableTelemetry": true}}' > "$app/distribution/policies.json"; skin
ok "your own policies stay" 'grep -q DisableTelemetry "$app/distribution/policies.json" && grep -q "your own" "$T/said"'
echo "$n checks ok"
