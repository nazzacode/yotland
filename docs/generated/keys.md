# All keys

Generated from the bind table in `hypr/hyprland.lua`. Do not edit.

`M` Super · `S` Shift · `C` Ctrl · `A` Alt · `RET` Enter · `SPC` Space · `ESC` Escape

## Windows

| Key | Does |
|---|---|
| `M-hjkl` | focus · walks tabs first |
| `M-S-hjkl` | move · h/l into the next window's tabs, out at the screen edge · j/k split · floating: snap slot (c → edge, edge → c / round, outward again → hug the screen edge, no gap) |
| `M-q` | close |
| `M-S-q` | force kill (SIGKILL the app: frozen) |
| `M-f` | fullscreen · app already fullscreen (video) → into its tile |
| `M-m` | maximise |
| `M-S-f` | tile fullscreen: app's fullscreen (video) fills its tile, not the screen |
| `M-v` | float |
| `M-c` | centre: floating → screen middle · tiled → side columns share the room evenly |
| `M-Tab / M-S-Tab` | next / previous window on this ws · walks every tab |
| `M-x` | urgent / last window |
| `M-C-hjkl` | swap with neighbour (no tabbing; sizes stay with the slots) |
| `M-C-m / M-C-t` | mirror columns / transpose columns ↔ rows (xmonad) |

## Tabs

| Key | Does |
|---|---|
| `M-t` | new stack / tab whole ws / untab |
| `M-i / M-S-o` | tab into left / pop out |
| `M-[ / M-]` | prev / next tab |
| `M-S-[ / M-S-]` | reorder tab |

## Workspaces

| Key | Does |
|---|---|
| `M-0..b` | workspace 0–b |
| `M-S-0..b` | send (stay) |
| `M-PgUp / PgDn` | workspace up / down |
| `M-S-PgUp / PgDn` | send up / down (stay) |
| `M-S-n` | name workspace (empty = clear) |
| `M-o` | overview (DMS: live thumbnails, drag windows) |

## Scratch

| Key | Does |
|---|---|
| `M-'` | scratch layer show / hide |
| `M-S-'` | window into scratch / back out (tiles) |
| `M-S-RET` | drop-down terminal (own layer, top slot) |

## Layout

| Key | Does |
|---|---|
| `M-←↓↑→` | move the border that way (floating: narrower / shorter / taller / wider) |
| `M-BackSpace` | reset: scratch → slot default · tiled → even columns / rows + default gaps |
| `M-\` | cycle layout |
| `M-r / M-S-r` | column width / row height → ⅓ ½ ⅔ (niri) |
| `M-S-m` | gapless on / off (this ws) |
| `M-- / M-=` | zoom: gaps + / - (window grows/shrinks; floating: resizes it) |
| `M-S-←↓↑→` | gaps: ↑ / ↓ top+bottom bigger / smaller · → / ← sides bigger / smaller |
| `M-drag / M-rdrag` | move / resize with mouse |
| `M-scroll` | workspace next / prev |

## Monitors

| Key | Does |
|---|---|
| `M-, / M-.` | focus monitor left·up / right·down |
| `M-S-, / M-S-.` | send window to monitor (stay) |
| `M-C-, / M-C-.` | move workspace to monitor left·up / right·down |
| `M-A-m` | full top bar → next screen (others keep the workspace pill; bin/bar-screen) |

## Apps

| Key | Does |
|---|---|
| `M-SPC` | leader (apgo) |
| `tap M` | leader (tap Super) |
| `M-RET` | terminal |
| `M-d` | launcher |
| `M-g` | find window: search all open, jump to it |
| `M-e` | files |
| `M-w` | wallpaper picker |

## Shell

| Key | Does |
|---|---|
| `M-/` | this cheatsheet |
| `M-S-t` | dark / light |
| `M-p / M-n` | top bar / dock: show / hide (Emacs p = up, n = down; bin/bars) |
| `M-S-p` | top bar: pills / plain text (bin/bars style) |
| `M-S-v` | clipboard |

## System

| Key | Does |
|---|---|
| `M-ESC` | lock |
| `M-S-ESC` | power menu |
| `M-A-- / M-A-= / M-A-0` | glass clearer / more tinted / default (bin/glass-level) |
| `C-A-Backspace` | frozen? rescue → login screen (or over ssh: hypr-rescue) |
| `A-SysRq-k / REISUB` | kernel: kill session / safe reboot (last resort) |
| `Print / M-S-s` | screenshot region |
| `S-Print / C-Print` | screenshot screen / window |

## Media

| Key | Does |
|---|---|
| `Vol+ / Vol- / Mute` | volume |
| `MicMute` | mic mute |
| `Bright+ / Bright-` | brightness |
| `Play / Next / Prev` | media |
