# Workspace names arrive via Syncthing (~/.local/state/yotland/shared) → apply them live.
# Syncthing writes a temp file then renames it in → watch the dir, filter on the filename.
dir=${XDG_STATE_HOME:-$HOME/.local/state}/yotland/shared
mkdir -p "$dir"
inotifywait -mq -e close_write,moved_to --format %f "$dir" | while read -r f; do
  [ "$f" = workspace-names.json ] && hyprctl eval 'yotland_apply_names()' >/dev/null
done
