# All keys

Generated from the table in `hypr/hyprland.lua` and the menu in `leader/tree.lua`. Do not edit.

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
| `M-r / M-S-r` | column width / row height → ⅓ ½ ⅔ (niri) |
| `M-- / M-=` | zoom: gaps + / - (window grows/shrinks; floating: resizes it) |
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

## The menu

Tap `Super`, then type the keys. Web apps from your configuration are added under `o`.

| Keys | Does | Direct key |
|---|---|---|
| `space` | launcher | `M-d` |
| `Return` | terminal | `M-RET` |
| `.` | repeat last |  |
| `o /` | open: search all apps | `M-d` |
| `o b` | open: browser |  |
| `o t` | open: terminal | `M-RET` |
| `o f` | open: files | `M-e` |
| `Tab Tab` | workspace: last workspace |  |
| `Tab o` | workspace: overview | `M-o` |
| `Tab r` | workspace: rename | `M-S-n` |
| `Tab m` | workspace: move to next monitor | `M-C-, / .` |
| `c r` | capture: region | `M-S-s` |
| `c w` | capture: window | `C-Print` |
| `c s` | capture: screen | `S-Print` |
| `c c` | capture: colour picker |  |
| `d w` | display: pick wallpaper | `M-w` |
| `d ]` | display: next wallpaper |  |
| `d W` | display: wallpaper off |  |
| `d b k` | display: brightness: brighter |  |
| `d b j` | display: brightness: dimmer |  |
| `d g h` | display: glass: clearer | `M-A--` |
| `d g l` | display: glass: more tinted | `M-A-=` |
| `d g 0` | display: glass: default | `M-A-0` |
| `h k` | help: key sheet | `M-/` |
| `h d` | help: key list (searchable) |  |
| `m space` | media: play / pause |  |
| `m n` | media: next |  |
| `m p` | media: previous |  |
| `m m` | media: mute |  |
| `m M` | media: mute mic |  |
| `m o` | media: next output |  |
| `m v k` | media: volume: louder |  |
| `m v j` | media: volume: quieter |  |
| `q l` | session: lock | `M-ESC` |
| `q s` | session: suspend |  |
| `q m` | session: power menu | `M-S-ESC` |
| `q R` | session: reboot |  |
| `q P` | session: power off |  |
| `q E` | session: log out |  |
| `s n` | shell: notifications |  |
| `s c` | shell: control centre |  |
| `s d` | shell: dashboard |  |
| `s p` | shell: processes |  |
| `s v` | shell: clipboard | `M-S-v` |
| `s t` | shell: notepad |  |
| `t b` | toggles: bluetooth |  |
| `t w` | toggles: wifi |  |
| `t d` | toggles: do not disturb |  |
| `t l` | toggles: night light |  |
| `t i` | toggles: keep awake |  |
| `t p` | toggles: top bar | `M-p` |
| `t n` | toggles: dock | `M-n` |
| `t t` | toggles: dark / light | `M-S-t` |
| `x x` | scratch: scratch layer | `M-'` |
| `x s` | scratch: window into / out of scratch | `M-S-'` |
| `x d` | scratch: drop-down terminal | `M-S-RET` |
| `x t` | scratch: terminal into scratch |  |
| `w h` | window: focus left | `M-h` |
| `w j` | window: focus down | `M-j` |
| `w k` | window: focus up | `M-k` |
| `w l` | window: focus right | `M-l` |
| `w H` | window: move left | `M-S-h` |
| `w J` | window: move down | `M-S-j` |
| `w K` | window: move up | `M-S-k` |
| `w L` | window: move right | `M-S-l` |
| `w f` | window: fullscreen | `M-f` |
| `w m` | window: maximise | `M-m` |
| `w v` | window: float | `M-v` |
| `w p` | window: pin |  |
| `w c` | window: centre | `M-c` |
| `w q` | window: close | `M-q` |
| `w R` | window: restart app |  |
| `w Q` | window: quit app |  |
| `w X` | window: kill app (force) |  |
| `w >` | window: send to next monitor | `M-S-, / .` |
| `w u` | window: urgent / last window | `M-x` |
| `w t` | window: tabs on / off | `M-t` |
| `w ]` | window: next tab | `M-l` |
| `w [` | window: previous tab | `M-h` |
| `w i` | window: tab into left | `M-S-h` |
| `w o` | window: pop out of tabs | `M-S-j` |
| `, r` | config: reload |  |
| `, s` | config: shell settings |  |
| `, u` | config: your keys and rules |  |
