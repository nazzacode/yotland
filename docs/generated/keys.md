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
| `M-S-f` | the video fills its window · again: back |
| `M-m` | mirror: left ↔ right |
| `M-z` | undo: windows back to where they stood |
| `M-S-z` | redo |
| `` M-` `` | clear the desk: tap = stay, hold = peek |
| `M-v` | float |
| `M-A-v` | all windows stand freely, air round them · again: back in their columns |
| `M-c` | centre: floating → screen middle · tiled → side columns share the room evenly |
| `M-Tab / M-S-Tab` | next / previous window on this ws · walks every tab |
| `M-x` | urgent / last window |
| `M-C-hjkl` | swap with neighbour (no tabbing; sizes stay with the slots) |
| `M-C-t` | transpose: columns ↔ rows (xmonad) |

## Workspaces

| Key | Does |
|---|---|
| `M-S-x` | last workspace: the one you were on before |
| `M-0..b` | workspace 0–b |
| `M-S-0..b` | send (stay) |
| `M-S-n` | name workspace (empty = clear) |
| `M-o` | overview: zoom out to every workspace · 0-b or arrows + RET go · / find a window · r name · drag windows |
| `tap M twice` | exposé: this workspace's windows side by side, every tab · type to find + RET · arrows / hjkl · drag onto a workspace · ESC |

## Tabs

| Key | Does |
|---|---|
| `M-t` | new stack / tab whole ws / untab |
| `M-i` | this window becomes a tab of the one on its left |
| `M-S-[ / M-S-]` | reorder tab |

## Shell

| Key | Does |
|---|---|
| `M-[ / M-]` | calendar from the left / control centre from the right |
| `M-/` | this cheatsheet |
| `M-p` | settings (p = preferences) |
| `M-S-t` | dark / light |
| `M-u / M-n` | top bar / dock: show / hide (u = up, n = down; bin/bars) |
| `M-S-v` | clipboard |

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
| `M-BackSpace` | even columns / rows, gaps stay (scratch: its default size) |
| `M-S-BackSpace` | the same, and the gaps back to default |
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

## Touchpad

| Key | Does |
|---|---|
| `3 fingers ← →` | swipe between workspaces, follows the fingers (4 fingers too) |
| `3 fingers ↑ / ↓` | swipe up: overview, follows the fingers · down: back |

## System

| Key | Does |
|---|---|
| `M-ESC` | lock |
| `M-S-ESC` | power menu |
| `M-A-Up / M-A-Down / M-A-0 / M-A-g` | glass stronger / clearer, on the light or dark side you are on · default / slider (bin/glass-level) |
| `C-A-Backspace` | frozen? rescue → Hyprland starts again, open apps are lost (or over ssh: hypr-rescue) |
| `A-SysRq-k / REISUB` | kernel: kill session / safe reboot (last resort) |
| `Print / M-S-s` | screenshot region |
| `M-C-s` | screenshot of this screen at once: file + clipboard |
| `S-Print / C-Print` | screenshot screen / window |
| `M-A-k / M-A-j` | louder / quieter |
| `M-A-l / M-A-h` | brighter / dimmer |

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
| `o W` | open: new web app |  |
| `o b` | open: browser |  |
| `o t` | open: terminal | `M-RET` |
| `o f` | open: files | `M-e` |
| `Tab Tab` | workspace: last workspace | `M-S-x` |
| `Tab o` | workspace: overview | `M-o` |
| `Tab e` | workspace: exposé | `tap M twice` |
| `Tab r` | workspace: rename | `M-S-n` |
| `Tab n` | workspace: next |  |
| `Tab p` | workspace: previous |  |
| `Tab m` | workspace: move to next monitor | `M-C-, / .` |
| `c r` | capture: region | `M-S-s` |
| `c w` | capture: window | `C-Print` |
| `c s` | capture: screen | `M-C-s` |
| `c c` | capture: colour picker |  |
| `d w` | display: pick wallpaper | `M-w` |
| `d ]` | display: next wallpaper |  |
| `d W` | display: wallpaper off |  |
| `d p` | display: wallpaper moves / stands still |  |
| `d b k` | display: brightness: brighter | `M-A-l` |
| `d b j` | display: brightness: dimmer | `M-A-h` |
| `h` | every key | `M-/` |
| `l g` | layout: gaps reset | `M-S-BackSpace` |
| `l r` | layout: mirror | `M-m` |
| `l t` | layout: transpose | `M-C-t` |
| `m space` | media: play / pause |  |
| `m n` | media: next |  |
| `m p` | media: previous |  |
| `m m` | media: mute |  |
| `m M` | media: mute mic |  |
| `m o` | media: next output |  |
| `m v k` | media: volume: louder | `M-A-k` |
| `m v j` | media: volume: quieter | `M-A-j` |
| `q l` | session: lock | `M-ESC` |
| `q s` | session: sleep |  |
| `q E` | session: log out |  |
| `q R` | session: restart |  |
| `q P` | session: power off |  |
| `q m` | session: power menu | `M-S-ESC` |
| `s n` | shell: notifications |  |
| `s c` | shell: control centre |  |
| `s d` | shell: calendar | `M-[` |
| `s p` | shell: processes |  |
| `s v` | shell: clipboard | `M-S-v` |
| `s t` | shell: notepad |  |
| `t b` | toggles: bluetooth |  |
| `t w` | toggles: wifi |  |
| `t d` | toggles: do not disturb |  |
| `t l` | toggles: night light |  |
| `t m` | toggles: timer: start, hold |  |
| `t i` | toggles: keep awake |  |
| `t p` | toggles: top bar | `M-u` |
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
| `w m` | window: maximise |  |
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
| `w ]` | window: next tab |  |
| `w [` | window: previous tab |  |
| `w i` | window: tab into left | `M-i` |
| `w o` | window: pop out of tabs |  |
| `, s` | settings: all settings | `M-p` |
| `, ,` | settings: the shell's own settings |  |
| `, b p` | settings: bar: pills |  |
| `, b t` | settings: bar: plain text |  |
| `, b e` | settings: bar: at the top |  |
| `, b E` | settings: bar: at the bottom |  |
| `, b w` | settings: bar: widgets |  |
| `, b s` | settings: bar: to the next screen |  |
| `, b d w` | settings: bar: dock: an icon per window |  |
| `, b d a` | settings: bar: dock: an icon per program |  |
| `, b k w` | settings: bar: workspaces: words |  |
| `, b k s` | settings: bar: workspaces: one strip |  |
| `, b k b` | settings: bar: workspaces: boxes |  |
| `, b k d` | settings: bar: workspaces: drawn small |  |
| `, b h f` | settings: bar: behind the letters: soft fade |  |
| `, b h n` | settings: bar: behind the letters: nothing |  |
| `, b h g` | settings: bar: behind the letters: glass strip |  |
| `, b h i` | settings: bar: behind the letters: three islands |  |
| `, g j` | settings: glass: clearer | `M-A-↓` |
| `, g k` | settings: glass: more tinted | `M-A-↑` |
| `, g 0` | settings: glass: default | `M-A-0` |
| `, g s` | settings: glass: slider | `M-A-g` |
| `, i s` | settings: app icons: soft (default) |  |
| `, i o` | settings: app icons: the apps' own colours |  |
| `, f r` | settings: font: Radio Canada |  |
| `, f s` | settings: font: Schibsted Grotesk |  |
| `, f h` | settings: font: Hanken Grotesk |  |
| `, f a` | settings: font: Atkinson Hyperlegible |  |
| `, f i` | settings: font: Instrument Sans |  |
| `, f g` | settings: font: Golos Text |  |
| `, f o` | settings: font: Onest |  |
| `, z =` | settings: size + corners: everything bigger |  |
| `, z -` | settings: size + corners: everything smaller |  |
| `, z 0` | settings: size + corners: default |  |
| `, z l` | settings: size + corners: slider |  |
| `, z k` | settings: size + corners: tabs taller |  |
| `, z j` | settings: size + corners: tabs shorter |  |
| `, z K` | settings: size + corners: bar taller |  |
| `, z J` | settings: size + corners: bar shorter |  |
| `, z r` | settings: size + corners: corners rounder |  |
| `, z s` | settings: size + corners: corners squarer |  |
| `, z c` | settings: size + corners: corners default |  |
| `, z a` | settings: size + corners: tabs + bar follow size |  |
| `, w k` | settings: workspaces: one more |  |
| `, w j` | settings: workspaces: one fewer |  |
| `, w 0` | settings: workspaces: twelve (default) |  |
| `, w 4` | settings: workspaces: four |  |
| `, w 6` | settings: workspaces: six |  |
| `, w 8` | settings: workspaces: eight |  |
| `, a` | settings: audio |  |
| `, c` | settings: colours |  |
| `, d` | settings: displays |  |
| `, l` | settings: lock screen |  |
| `, n` | settings: network |  |
| `, o` | settings: notifications |  |
| `, p` | settings: power + sleep |  |
| `, k` | settings: your keys |  |
| `, u` | settings: your rules and screens |  |
| `, m` | settings: this menu |  |
| `, r` | settings: reload |  |
