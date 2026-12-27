# Yotland design spec

Apple Liquid Glass, a notch **tighter** than Apple: less padding, same legibility.
Colour = DMS theme (`dms/yotland-theme.json` → `~/.cache/DankMaterialShell/dms-colors.json`).
Size = `tokens.json` (this dir). One number, one place; nothing downstream hardcodes it.
Corners: `design corner 0..20` per machine (default `radius`), windows + bar + menus together.

## Tokens (logical px, at size 1)

| token  | value | meaning                                              |
|--------|-------|------------------------------------------------------|
| text   | 15    | UI text: bar labels, tab titles, panels              |
| tab    | 28    | window tab height                                    |
| bar    | 28    | bar height (the pill; plain bar the same)            |
| edge   | 4     | screen edge to bar                                   |
| label  | 16.5  | letters of the bar: read from further away than a menu |
| dock, lift | 37, 12 | an icon in the dock, the air under and around it |
| rest | .88 | how strong a dock icon is while its program is not running; its colour goes down three times as much (to .64) |
| icon   | 18    | panel and bar icons                                  |
| pad    | 8     | padding inside a pill, sides                         |
| gap    | 4     | between pills                                        |
| radius | 8     | windows, popups, pills, tiles                        |
| hover / fill / press | .05 / .10 / .16 | how much ink a surface gets under the pointer, as a button, when chosen |
| ink    | .88   | strength of a switched-on control                    |
| font, mono | Radio Canada, JetBrainsMono Nerd Font | UI and code family  |

Readers: `tokens.py` (Python), `hypr/design.lua` (Lua), `qml/Tokens.qml` (Quickshell). Same rule in each, `tests/tokens_test.py` compares.

## Size: one slider
Control centre › Size, `ui-size +|-|1..9|show`: nine notches, 5 = the middle (size 1.133: text 17, bar 32 with letters 19, dock 42). A notch = one pixel
of text, two of bar and tabs, about two of the dock, so nothing runs ahead (`tests/tokens_test.py`). Kept per computer in `~/.local/state/yotland/size.json`.
`design size +|-|N` is the same number without notches; `design tab N`, `design bar N` pin those two, `auto` lets them follow again.
Live, no reload: the shell reads design.json; Hyprland gets `yotland_size()` (tabs, corners, the bar's share of the top gap), and the bar reserves its new
height once, 350 ms after the last notch, so windows do not twitch. The panel keeps its width while the hand is on the slider.

## Controls
One file each in `qml/`. `design sheet` opens a page with all of them, dark and light (key L). Nothing else draws a switch or a slider.

| control | file | used in |
|---------|------|---------|
| switch  | `Switch.qml` | every DMS toggle (`DankToggle`), Wallpick |
| slider  | `Slider.qml` | every DMS slider (`DankSlider`): glass, volume, brightness, settings |
| button  | `Button.qml` | design page, Wallpick; `DankButton` takes the same fills and height |
| tabs    | `Tabs.qml`   | design page, Wallpick; `DankButtonGroup` takes the same fills |
| row, menu | `Line.qml`, `Menu.qml` | design page; DMS rows take hover / press from `Theme.rowHover`, `rowSelected` |
| label, glass | `Label.qml`, `Glass.qml` | all of the above |
| icon    | `Icon.qml`, `icons.js` | every DMS icon (`DankIcon`) |

Controls are one ink on glass: on = more ink, off = less. No accent fills. The theme's blue stays for keyboard focus (`Theme.accent`).

Icons: Lucide (ISC), outline; filled = on. `icons.js` maps the Material names DMS uses; a name it lacks falls back to Material Symbols,
thin. Lucide has no filled set: on and off differ by glyph (bell, bell-off).

## Two kinds of see-through
- Desktop glass: bar, dock, popups, terminal. The Glass slider in the control centre (`glass-level`).
- Web page glass: pages inside the browser, see web apps.

## Plumbing
- hypr: `hypr/design.lua` → `hyprland.lua`, `glass.lua`. Live on reload.
- DMS: `bin/dms-design` writes `~/.local/state/yotland/design.json` (sizes; the shell watches it) and what only settings can say into
  `~/.config/DankMaterialShell/settings.json`. `hypr/hyprland.lua` runs it before the first DMS start.
- DMS source: `design/dms/install.sh` copies `qml/` into the shell at build, `pkgs/patches/dms-design.patch` makes its widgets draw with it.
- Window tabs: `hl.plugin.glass_tabs.font(name, px)`, called from `glass.lua`.
- Font: `design font` lists the installed choices, `design font NAME` switches live. A new family: `FONTS` in `bin/design` and `fonts.packages` in `modules/session.nix` (rebuild).

- **Fresh machine**: no settings.json → `dms-design` starts from `dms/settings.json`. An existing settings.json is never replaced.
- **DMS QML**: `pkgs/patches/dms-*.patch`, order in `pkgs/dms-shell.nix` (calm → bar-plain → icons → design last).

## Surfaces
One base, one step up. Every window DMS draws (settings, control centre, popups, launcher, notifications):
- base = `surfaceContainer` at popupTransparency, on blurred wallpaper.
- card, field, tile = `surfaceContainerHigh` at 50% (`foregroundLayerTransparency`). Was opaque: cards cover most of the
  settings window, so it read as flat grey #2c2c2e beside popups at #1d1d1e.
- selected row = text colour at 10% (dark) / 8% (light); hover 5%. No outlines, no accent fills. Accent = an icon that is on, focus.
- Tint also needs hyprglass: `glass.lua` matches layer names exactly; a popup missing from its list gets blur only and looks lighter.

## Top bar: plain | pills
`bars style [pills|plain|toggle]`, kept in `~/.local/state/yotland/bar-style`. Plain = text alone, no fills, no blur, no glow.
What lies behind the letters: `bars set shade fade|none|glass|islands` (`bar.json`, live; Arpeggio `, b h`):
- **fade** (default): each part (left, middle, right) takes dark or light letters, over ONE even strip, edge to edge (`BarShade.qml`): on the wallpaper,
  under the windows, gone at 8 × the letters' depth. The faintest strip on which all three read (contrast 4.5); one ink for all unless two save .12 of it.
  Never a shade under one part alone: that is a black patch in the sky. At most .42 dark or .3 pale, in the picture's own colour. On a 3072 px
  screen 33 of 69 wallpapers get one, 12 of those .16 or less; a 1920 px one needs more, the workspaces cover more of the picture there.
- **none**: no strip, each part its better ink; the workspace names keep the shade under them. Clock and icons cannot always be read.
- **glass**: grey glass (38 39 42; light mode 236) edge to edge, as deep as the bar. **islands**: three plates, `edge` from the screen, corner `radius`.
  `BarPlate.qml`; the compositor blurs. Letters follow light/dark mode. Thickness .52 to .68, solved per wallpaper.
`bin/bar-ink` measures the whole film for all four at once → `ink.json`, so a switch needs no new look. `tests/bar_ink_test.py`.
One line, between two groups of text (clock | stats). Never between icons: each stands in a 20 px box, 12 px to the next, so ink gaps
land within 2 px of each other. Battery: level drawn as fill, a bolt instead of it while charging.

Workspaces: `bars set ws words|strip|boxes|outlines` (Arpeggio `, b k`). Default words: all twelve as key + name, evenly spaced, no boxes; line = the open one,
dot = has windows. strip and boxes: the same cells drawn, the open one filled. outlines: each drawn small with its windows.
Exact, in em = the bar's text size (`Theme.barTextSize`, same as the clock, never a number of its own; at 17 px in brackets), for whoever draws this bar again:
- cell 3.92 (67) + gap .12 (2); strip 4.35 + 0; boxes 4.35 + .35. One width for all: "a" takes as much as "home". No room (screen − 40 em): cells shrink,
  down to the longest word + .3; then each its own width. `qml/words.js`, `tests/words_test.py`.
- key to name .3. All in the full ink of the clock, open or not, empty or not: paler was gone in the leaves (Forest). The open one = its line + medium weight.
- line: cell − .7 (55) × .12 (2); dot .23 (4); both centred .42 (7) under the baseline. Open on another screen: line at half strength.
- under the words a soft shade in their own shape (bold, blurred .6, five on top of each other), strength and colour = `soft`, `halo` in `ink.json`: what they
  need for contrast 4.5 on the worst of the film, at most .7, one number for all words, 0 on most pictures. None on glass or islands, none in boxes.
- press lands anywhere in the cell, full height of the bar; pointer = `fill` over cell × 1.76 (30).
- strip 1.65 high, corner .41, edge .42, dividers .24. boxes 1.53, corner .35, edge .3 (.5 with windows). With windows: fill .12.
Outlines: geometry `qml/outlines.js` (pure, `tests/outlines_test.py`), data `Services/OutlineService.qml`: Hyprland's event socket, no clock; one
`j/clients` 150 ms after the last event. A resized tile has no event of its own → `hyprland.lua` sends `custom>>shape`. Floating window
moved by mouse → drawn right at the next focus change.

Music: four bars in one icon square (20): 2 wide, 4.6 apart, 4 to 16.6 high, round ends, centred. `MusicBars.qml`: two slow waves a bar, no two in step,
closed after 8 s; 15 steps a second by a timer, so the bar is drawn 15 times a second and not at the screen's rate; no sound is read. Paused: down to dots in
.44 s, .8 strong, nothing drawn after that. Reduced motion: one still pose. No player: no square. Pointer on it = name and keys.

The bar takes height from the top gap, not on top of it: gap v is measured from the screen edge, so windows start as far from the
top as from the bottom (`outer` in hyprland.lua).

Pills and dock: least tint that keeps the text readable, solved in `legibility.py › PILL`. hyprglass darkens only the bright parts of
the wallpaper (dark mode) or lifts only the dark parts (light), so the tint is about half of before and the picture shows. Worst case
over the wallpapers at glass .18: dark label Lc 70, idle number 54; light 54 and 45. `tests/legibility_test.py` holds the floors and compares glass.lua.
Computed from the shader's formula, not measured on a GPU.

## Glass: one line
Solid light · clear · solid dark on one slider (control centre, and the OSD). P in -1..1 = DMS's light/dark (sign) + the glass level (size):
`glass-level at P`, `glass-level pos`. No new state, so the Dark switch and M-S-t move P by themselves; M-A-↑ ↓ change the strength on the side
you are on. The middle holds on (in at .04, out at .08) and light turns to dark on the way out. At rest there, the wallpaper picks the letters (bin/bar-ink).
- While a hand is on it only the shell turns. Apps follow once, 250 ms after it lets go: one theme run, one color-scheme write.
- Strength of a tier = the larger of the line (0 · what the worst wallpaper needs · .96) and what its text needs on this wallpaper (Lc ≥ 60).
  So windows clear all the way on a dark picture in dark mode, and hold at a frost elsewhere. The terminal is solved for every wallpaper.
- Popups lie over anything, so they are solved for every grey (`legibility.py › POPUP`): dark .12 fill at clear, light .54. The second text
  moves towards the first as the glass clears. `Theme.popupGlass` = the popup itself; `popupTransparency` = what lies inside one, as before.
- Tests: `tests/glass_level_test.py` (scratch home), `tests/legibility_test.py` (9 positions, every measured wallpaper).

## Logo menu
One flat list of words, no icons, no second mark. Yotland + the day it was built from + commit (`/etc/yotland/version`) · computer, memory, free disk ·
Settings · the ways to leave. Arrows, Tab, Enter, Esc. `dms/plugins/yotlandMenu/YotlandMenu.qml`.

**Ways to leave** (`Services/Leaving.qml` in dms-menu.patch): Lock, Sleep, Log out, Restart, Power off. Same words, same order in the logo menu,
the control centre (power button, opens in place), Super+D, Super+Shift+Esc and the letter menu. Each acts at once; only Power off asks, in its own row
("Power off? press again"), 4 seconds, then forgotten. A double click or held Enter is one press.

## Letter menu
Tap Super. Two columns on every page, letter and word close together, no icons; `+word` = a page of its own, as in Emacs. The direct key (`M-f`) very quiet at the
right end: the menu is where you learn it. Last line: the keys that lead out, only those that do something here. The popups' glass (`Theme.card`, read from
`glass.json`), letters in one ink, three strengths. Over the dock where the dock stands. `arpeggio/shell/Menu.qml`.

## Settings
`arpeggio/shell/Settings.qml`: one window, one list, search on top, on the right a small desktop that shows what the chosen setting does. Opened by `, s`,
the logo menu and Super+D "settings" (`bin/yot-settings [row]`). ↑ ↓ or j k move, ← → or h l change, Enter = next choice or do it, any other letter
searches (/ first for h j k l), Esc.
- The window keeps nothing. Each row (`settings.json`) names the command that sets it and where its value is read. New setting: first the command,
  then one line there. `arpeggio/tests/settings_test.js` runs every command with every value.
- The picture is drawn from the values (`SettingsPicture.qml`), so it is never out of date and shows a choice before it is made.
- About thirty rows. What is rarely changed stays in the shell's own settings, the last row.

## Dock
Icons on the picture: no plate, no line, no dots. Under them the top bar's strip, mirrored (`BarShade.qml`, `low`): edge to edge, on the wallpaper under the
windows, full to the icons' top edge, then 168 px of the same slow way out. Own measure behind the dock (`dock` in `ink.json`, `bin/bar-ink`), so that the
outline of every icon, resting ones too, stands at least 3:1 on what is behind it. In this order, only as far as needed: the strip (.2 at the least, .3 at the
most, .42 on leaves: on an even picture that is a dark band), a soft shade past the icon's edge in its own shape (`soft`, `DockGround.qml`), a little light in the icon itself (`tone`, at most .35). On a white picture
(`bright`) no shades: strip .14, the icons drawn for a light ground, and ink in them (`tone` < 0). The ground decides, not the light / dark mode.
Inside a resting icon lies the picture's average colour, so no leaf shows through. Under the pointer = as running. All of it moves on the dock's own spring.
No hairline, as the top has none. Running = full colour, only pinned = `rest`. Icon = `dock`, air = `lift`; from one centre to
the next 1.55 icons; too many for the screen → all shrink. It follows Size, with the bar. `dms-design` writes its numbers at every start: change them here, not in the settings.
One icon per window, an app's windows side by side, oldest first, so icons stay put when windows move. `bars set dock apps` = one per program.
There on an empty workspace, gone once it has a window (it then takes no space, so the gap below windows equals the one above);
push the bottom edge to see it. M-n turns it off.
Bar at the bottom too (`bars edge bottom`): the dock stands on it and slides away behind its line, never over the letters; no pushing then, the edge is the
bar's. The letters are measured at that edge, and the gap below windows is the one the top had.

Hover: a card with a small live picture and its title, over the icon: of that window, or with an icon per program of all its windows, the bright title the one the pointer is on. After 150 ms, glides from app to app, gone when the pointer leaves both; the dock stays still. No window = only the name. Click = go there, middle click or × = close it. Three pictures a second, only
while it is open. `qml/Peek.qml` (knows nothing of the dock: `show([{ top, title, icon, shape }])`, `go`, `shut`), `Modules/Dock/DockPeek.qml` in dms-peek.patch.

## App icons
One program, one folder: `logos/` (`yot-logos`, README there). Runs on rebuild and when an app arrives.
- soft (default): no tiles. Each logo cut down to its mark, chroma held to one ceiling (OKLCH ≤ 0.105), black-and-white logos in paper or ink, box
  92% of the canvas ± weight so all look equally large. Drawn for dark and for light ground.
- off: the apps' own icons.
- one colour, always made as well: tab strip, tray, notifications. Shaded where shown, in the ink of the letters beside it.
Source art stays on the machine; the repo holds the generator and the few one-colour logos Simple Icons lacks.

## Colour
- Apple's system colours are too bright. Reference = VS Code's UI colours, a little more pastel.
- Dark: accent blue #8fb1d9 · green #93c79c · terracotta #d9a07c · red #e09080. Light, the same hues darker: blue #4a76a8 · green #5f9e6e · terracotta #c0784f.
- Selection = neutral fill, not an accent fill. Accent marks focus, never a big surface.

## Legibility: glass is solved, not tuned
Theory, code `legibility.py`, data `backdrop.json`:
- **Seen backdrop** E = c + (1−α)·B. B = wallpaper after Hyprland blur (grey level), α = tint alpha, c = light the tint adds.
- **Legible** ⇔ APCA Lc(text, E) ≥ target at the backdrop's *worst* end: dark text vs darkest B, light text vs brightest.
- **Target** by role, moved by the glass slider L: body 75 / label 60 at L=.5, ±15 at L=0|1 (APCA levels: 60 = min for labels, 75 = body, 90 = fluent).
- **Clearest glass** = least α that passes: α = (E* − B)/(T − B). T = frost #ececee (light) / smoke #1e1e1e (dark). E* = grey where text just hits target.
- **Envelope** B ∈ [18, 227] = 22 wallpapers through the blur (p5 of day clips, p95 of all). Night clips (europe, antarctica, earth-iss) are out of light-mode's envelope: frost there reads ≈ Lc 57.
- **Consequence**: light mode + dark text cannot be clear glass on these wallpapers (dark B). It's frost (α ≈ .7–.85) or illegible. A thin white veil (α .2–.5) = *fog*: neither glass nor paper, low Lc and milky. Avoid the fog band.
- **Renderer trap**: ghostty `alpha-blending = linear-corrected` premultiplies in linear light; Hyprland blends sRGB → a light tint adds ~1.8× the light (#e4e4e8 @ .34 added 141, not 78 → bright wallpaper clipped to white). `paint(linear=True)` requests the colour that lands as T.
- **Blur contrast can't fix it**: Hyprland `blur:contrast` gain keeps 0 at 0; solved α unchanged for k .89 → .55.
- **Tiers**: `tiers(mode, L)` gives one α each for sidebar, content, popover. Bar + dock + browser sidebar + page sidebar = sidebar; terminal + page = content; popups + page menus = popover. Pages follow within 1 s.
- **Consumers** (bin/glass-level writes all on every L change): ghostty themes bg + opacity (body; live via SIGUSR2), the browser's sidebar. Recalibrate after wallpaper changes: `nix-shell -p "python3.withPackages(p:[p.numpy p.pillow])" --run "python3 legibility.py walls <frames>.png"`.
