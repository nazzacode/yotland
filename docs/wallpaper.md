# Wallpaper

Option: `yotland.wallpaper.enable`. Files: `scripts/livewall.sh`, `wallpick/`, `shaders/`.

`Super+W` opens the picker. Arrow keys to browse, Enter to choose, Escape to leave.

| Kind | Where | Drawn by |
|---|---|---|
| video | `~/Pictures/wallpapers/live` | mpvpaper |
| still | `~/Pictures/wallpapers/static` | the shell |
| shader | `shaders/*.glsl` | neowall |

Three shaders are included. No videos or photographs are. A shader uses the Shadertoy form, one `mainImage` function; before one is shown its cost is measured, and one that is too slow for your GPU is refused.

Video stops on battery and starts again on mains power.

From a terminal: `livewall next`, `livewall off`, `livewall pause`, `livewall resume`, `livewall <file>`.
