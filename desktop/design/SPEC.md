# Yotland design spec

Apple Liquid Glass, a notch **tighter** than Apple: less padding, same legibility.
Colour = DMS theme (`dms/yotland-theme.json` → `~/.cache/DankMaterialShell/dms-colors.json`).
Size = `tokens.json` (this dir). One number, one place; nothing downstream hardcodes it.
Corners: `design corner 0..20` per machine (default `radius`), windows + bar + menus together, Zen's menus too. Its tab rows do not follow yet.

## Tokens (logical px, at size 1)

| token  | value | meaning                                              |
|--------|-------|------------------------------------------------------|
| text   | 15    | UI text: bar labels, tab titles, panels              |
| tab    | 28    | window tab height                                    |
| bar    | 28    | bar height (the pill; plain bar the same)            |
| edge   | 4     | screen edge to bar                                   |
| label  | 16.5  | letters of the bar: read from further away than a menu |
| dock, lift | 37, 10 | an icon in the dock, the air under and around it |
| rest | 1 | how strong a dock icon is while its program is not running. 1 = as strong as all: .72 looked faded (2026-12-28), .92 still did (2026-12-30) |
| icon   | 18    | panel and bar icons                                  |
| pad    | 8     | padding inside a pill, sides                         |
| gap    | 4     | between pills                                        |
| radius | 8     | windows, popups, pills, tiles                        |
| menuRow, menuEdge, menuPad, menuIcon, menuGap, menuLine, menuWide | 26, 4, 8, 16, 6, 7, 180 | a menu's own sizes, see Menus. A list in a panel stays at 30 |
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
| row in a panel | `Line.qml` | design page; DMS rows take hover / press from `Theme.rowHover`, `rowSelected` |
| menu    | `MenuList.qml`, `MenuRow.qml` | every menu, see Menus |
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
The dock goes with it: under pills it has nothing behind it. One moment for both (`Theme.barPlain` → `Tokens.pills`): the new bar is built and painted unseen over the
old one, then takes its place in one step, for the compositor's glass is there or not; the strips and the dock's ground go softly, in `calm` (`BarSet.qml`; two
windows, because a window's layer name, by which the glass goes, cannot change). The old one stays until the new one has been shown. The room at the screen's edge is held by a third, empty window (`bar-room`), so no window moves. Letters in a pill follow light / dark mode, not the wallpaper.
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

The gap at the bar (`outer` in hyprland.lua): small gaps are measured from the bar, so top and bottom are equally wide and each press of Super+= moves both.
Large ones are measured from the screen edge, so windows start as far from the top as from the bottom. Between 12 and 82 px it eases from one to the other.

Temperature: on a computer with a battery, only the degrees, first of the bar's right side (`dms/plugins/heat`): there from 70°, gone again below 66°. No icon, no box.
The letters turn slowly: pale yellow at 70°, apricot at 82°, red at 95°; darker ones of the same hues where the bar has dark letters.
Mean of 8 s, so one busy moment does not blink.
Battery: last, its percentage with the sign; a bolt before it while the cable is in, also when full.

Pills and dock: least tint that keeps the text readable, solved in `legibility.py › PILL`. hyprglass darkens only the bright parts of
the wallpaper (dark mode) or lifts only the dark parts (light), so the tint is about half of before and the picture shows. Worst case
over the wallpapers at glass .18: dark label Lc 70, idle number 54; light 54 and 45. `tests/legibility_test.py` holds the floors and compares glass.lua.
Computed from the shader's formula, not measured on a GPU.

## Glass: one line
Solid light · clear · solid dark on one slider (control centre, and the OSD). P in -1..1 = DMS's light/dark (sign) + the glass level (size):
`glass-level at P`, `glass-level pos`. No new state, so the Dark switch and M-S-t move P by themselves; M-A-↑ ↓ change the strength on the side
you are on. The middle holds on (in at .04, out at .08) and light turns to dark on the way out. At rest there, the wallpaper picks the letters (bin/bar-ink).
- The name "Glass" beside the line, pressed: from solid it glides (.9 s) to the glass you last had, pressed again back to the solid you last had. `glass-last` keeps
  P of both ("0.120 -1.000"), so white and a dark glass are one press apart; a press on the way turns it round, a hand on the line stops it. `GlassState.press()`, `dms-glass-press.patch`.
- That press is seen as a wipe: a still of each screen lies on top (`Modules/GlassWipe.qml`), the level and the apps go straight to the end under it,
  and once there is time to draw again (four pictures in a row under 20 ms, .35 to .8 s after) the still is cut away from the left in .8 s, its edge soft over 120 px
  with a faint line of light. Its clock is the pictures that reached the screen, one step each: a late one holds it up, it never jumps. Pressed meanwhile, it is over at once. The glide stays for: no
  still within .45 s, a locked screen, animations off. `dms-glass-wipe.patch`.
- While a hand is on it only the shell turns. Apps follow once, 250 ms after it lets go: one theme run, one color-scheme write.
- Strength of a tier = the larger of the line (0 · what the worst wallpaper needs · .96) and what its text needs on this wallpaper (Lc ≥ 60).
  So windows clear all the way on a dark picture in dark mode, and hold at a frost elsewhere. The terminal is solved for every wallpaper.
- Popups lie over anything, so they are solved for every grey (`legibility.py › POPUP`): dark .12 fill at clear, light .54. The second text
  moves towards the first as the glass clears. `Theme.popupGlass` = the popup itself; `popupTransparency` = what lies inside one, as before.
- Tests: `tests/glass_level_test.py` (scratch home), `tests/legibility_test.py` (9 positions, every measured wallpaper).

## Logo
Picked 2026-12-28: **side-glass** is the logo, side-white where nothing lies behind to shine through, above-* in a square, full-* with what the name stands for.
Capitals at weight 380 (300 was too thin beside the star). In the bar the star alone, glass (`Knot { glass: true }`): the picture shows through, the edge is lit from the top left, also while it turns; one turn when its menu opens.

## Menus
One recipe: `qml/MenuRow.qml` in `MenuList.qml`; in the shell with ground and edge = `Widgets/MenuCard.qml` (dms-menus.patch).
Logo, launcher, dock, tray, bell, notification, process and bar right-click menus. Row 26, menu to row 4, row to text 8, icon 16 then 6, between groups 7 with a hairline in the
middle, text 15. Row corner = menu corner − 4. As wide as the longest word, at least 180. All follow Size and the corner. One icon in a menu: every word stands in that line.
Under the pointer or the keyboard: `fill`; what closes or deletes is tinted red as well, its words stay ink (red words could not be read on light glass).
**Zen**: same numbers for page, tab, space and `⋯` menus: `bin/dms-design` writes `chrome/yotland-menu.css`, rules in `zen/userChrome.css`, read again while Zen runs.
Not these: letter menu, control centre, settings, command bar, a page's drop-down, GTK programs' own menus.

## Logo menu
One flat list of words, no icons, no second mark, no facts: Programs (the launcher, so a dead Super key locks nobody out) · About Yotland (opens Settings there: version, computer,
memory, free space) · Settings · the ways to leave. Arrows, Tab, Enter, Esc. `dms/plugins/yotlandMenu/YotlandMenu.qml`.

**Ways to leave** (`Services/Leaving.qml` in dms-menu.patch): Lock, Sleep, Log out, Restart, Power off. Same words, same order in the logo menu,
the control centre (power button, opens in place), Super+D, Super+Shift+Esc and the letter menu. Each acts at once; only Power off asks, in its own row
("Power off? press again"), 4 seconds, then forgotten. A double click or held Enter is one press.

## Letter menu
Tap Super. A compact block, bottom centre: three rows on every page, more only where its columns would grow wider than 62 letters' height (`arpeggio/shell/Fit.qml`;
one line across the screen was too wide, 2026-12-28). Letter and word close together, no icons; `+word` = a page of its own, as in Emacs. The direct key (`M-f`) very quiet at the
right end: the menu is where you learn it. At the right end, small: the keys that lead out, only those that do something here. They never add a row. The popups' glass (`Theme.card`, read from
`glass.json`), letters in one ink, three strengths. Over the dock where the dock stands. `arpeggio/shell/Menu.qml`.

One line to type in (search, the name of a workspace: Super+Shift+N) = `Field.qml`, the same glass at the same place. Empty name = no name.

## Control centre
A row that opens something has a small chevron at the right, no other row has one; what can be pressed gets a ground under the pointer. Sound and Microphone: a row each,
the icon mutes, the line is the level, the chevron folds the list of devices open in place (a tick at the one in use). No microphone, no row. `dms-sound-rows.patch`.

## Cheat sheet
Super+/. Keys 1.35 ×, words 1.15 × the body text: read from a step away. `arpeggio/shell/SheetBasics.qml`.

## Super+D
Opens as one quiet line. ↓, Tab or the small ⌄ in the box: every installed app under it, a to z, web apps too, in colour, icon over name, five across. The same
key, ↑ from the first line or Esc: away again. Typing searches as always, and results keep their one-ink icons. `dms-apps.patch › AllApps.qml` (`across` 1 or 2 = lines).

Large and few (`dms-command-bar.patch`): one field in letters × 1.74, apart from it a card with at most six rows, the name large, at the right what Enter does
(Open, Run, Copy) or what it is (File, Folder, Setting). Beside programs, windows and the five ways to leave:
- a sum: `design/qml/sum.js`, a reader of its own, never eval; + - × ÷ ^ % and brackets. Enter copies the answer. A date or a phone number is no sum.
- files and folders from three letters on: `bin/find-files` (fd), only the home folder, never hidden ones. They come late and never move the row you chose.
- Dark, Night light, Quiet: the control centre's three with their switch. Enter flips it and the bar stays.
A setting shows only if it is called that, or for a hidden word in full. Tests: `tests/sum_test.js`, `bin/tests/find_files_test.py`.
Two panes in one window = `WindowBlur.gapY/gapHeight`; their corners go in steps, for Hyprland blurs the whole box when a region has too many rectangles.

**Listening** (`dms-listen.patch`): the microphone is on from the moment the box is open until the first key, Esc or a minute of silence. Only sign: five
small bars where the magnifying glass was, nothing at the right, and under it only what is really found: no "Nothing found", and Ask waits .8 s after the last word; the words come into the box itself. `bin/listen hear` records as the voice bar does, but only ever cancels: no paid clean-up.
What a line means = `design/qml/spoken.js`, no AI: "open Linear for me" → Linear, "log me out" → Log out, "good night" → Lock; none of these goes to `bin/ask`.
Said and clear → done .8 s after the last word. Log out, Restart and Power off are only chosen: Enter does them. Overheard talk is searched, never sent;
a question is. Off: `listen off` or the settings. Tests: `tests/spoken_test.js`, `bin/tests/listen_test.py`, `nix build .#checks.x86_64-linux.listen`.

**Asking** (`dms-ask.patch`, `bin/ask`): a plain request ("volume 20", "cue the music", "name this workspace web") is one row, Run; it needs no model and no key.
The line stays in the box and what was done stands under it with its Undo; the next key begins a new line. An answer is plain text, and go on typing and the talk goes on. Said, it does itself .8 s after the last word.
"light mode" keeps the row with the switch, and Enter goes to the side that was named. "Open in chat" takes a talk to the chat program. A message is a draft with
Open in WhatsApp: nothing is ever sent. What it may do = `ACTIONS` in `bin/ask`, a fixed list, `PLAIN` the words for it; `think()` alone knows which model is asked.
Without `yotland.ask.model` the plain ones are all there is. The picture behind is dimmed by .06, no more. Heard: the wave in the box is `bin/loud`, it keeps nothing. Test: `tests/ask_test.py`.

## Overview, Exposé
As few words as work. Overview: key and name under each workspace, `/ find  r name  esc` at the bottom. Workspaces in use are large, the empty ones
one small row at the foot (`expose.js › plan`); behind them the wallpaper out of focus, never a flat dark (`Frost.qml`). A window's picture has its own glass but not
the blur the compositor puts under it: the same sheet, cut to its place, lies behind each. Windows are dragged onto any workspace, small ones too; Esc then stays where you were. Exposé: the app's icon under each window, the title only under the chosen one; in the strip key and name, the empty one is a faint pane.

Switching workspaces (`yot-switch slide|step`, slide by default): step = the screen steps back a little, moves over, comes close, 0.24 s (`Stride.qml`, the overview's pictures).
Only Super with a number; fingers and the wheel slide.

## Keys on screen
`show-keys on|off`, for films; off by default and after logging out. The keys just pressed, bottom right, 1.3 s. Nothing reads the keyboard: our own bindings
(`keys.lua › K.pressed`) and panels (`Ear.qml`) report themselves, `pressed.js` lets through Super with a key, and Enter, Esc, arrows. Letters typed in the
letter menu are not shown either.

## Settings
One window, the only one (`design/settings/SettingsModal.qml`, in the place of the shell's own; its frame, `dms ipc call settings …` and every link to it stay).
As GNOME does it: pages on the left, plain rows on the right. Displays, Network, Bluetooth, Sound, Look, Bar and dock, Keyboard shortcuts, Power, About.
Opened by Super+P, `, s`, the control centre's gear, the logo menu, Super+D (`bin/yot-settings [page | row]`). Floats, 860 × 620 × Size.
- Keys: ↑ ↓ or j k a row, ← → or h l change, Enter = next choice or do it, Tab or Ctrl+↑ ↓ a page, any other letter searches all pages, Esc.
- A row = name left, right one of: switch (off/on), list (▾), slider with its value, button. Groups on a `hover` ground, `Box.qml`. No text that explains.
- The window keeps nothing. Each row (`rows.json`, read live) names the command that sets it and where its value is read. New setting: first the
  command, then one line there; it is in Super+D too. `design/tests/settings_test.js` runs every command with every value.
- Displays, Network, Bluetooth, Sound draw the shell's services. A display change goes back after 12 s unless kept.
- What is rarely changed is on no page: About › "Everything else is in the file".

## Notifications
As drawn on the website (2026-12-29). `pkgs/patches/dms-notes.patch`. em = the menus' text size (15; 18 at Size 1.2):
- card 20 wide, about 4 high (360 × 73 at 1.2), corner `radius`, hairline .12 of the ink; .6 between two; top right under the bar.
- the program's one-ink mark 1.5, in the middle of the height, else a bell; critical = a red sign. Then .9, then the text; 1 to each side, .85 above and below.
- title 1, weight 500; under it ONE line, .87, at .78 of the ink. Too long: "…"; line breaks become spaces. A click, or the arrow under the pointer, opens the whole text.
- ground = `surfaceContainer` at .84 at least (`legibility.py › NOTE`), in dark and light; the Glass slider only adds to it. 4.5:1 over every grey, glass below or not.
- pointer on it: it stays, cross and arrow on the title's line, the actions in a row below.
The list behind the bell (`pkgs/patches/dms-notes-list.patch`) is this card too: same width, mark, title and line; .7 above and below, no hairline, faint fill; when on the right, the cross under the pointer.
On top "Notifications", Clear, and a bell that keeps them away. The same news again only counts up (3 ×). A click = what it is about, else the whole text. The shortcut opens the same list, never a window.

## Dock
What is behind it, `bars set ground` (2026-12-28): **blur** is the default. **fade** the top bar's strip, mirrored (`BarShade.qml`,
`low`): edge to edge, on the wallpaper under the windows, full to the icons' top edge, then 168 px of the same slow way out. **shelf** grey glass, `lift`
round the icons, corner `radius`, as thick as the bar's plates. **blur** the strip over a blurred picture, both melting upwards; the wallpaper's thumbnail,
since the compositor's blur can only end in a line (a moving wallpaper blurs as a still). **none**. Pills in the bar = none, whatever is chosen: below.
Never a shade round an icon: it is a halo (until 2026-12-27 `soft`). Never light or ink in it either: washed out (until 2026-12-30 `tone`). `dock` in
`ink.json` (`bin/bar-ink`) adds a breath of shade under dark and restless pictures, .12 at the most, none on a pale one; `bright` = the icons drawn for a light
ground. The ground decides, not the light / dark mode; `bare` = the same without a strip. Under the icons there is less air (`lift` - 7) than round them.
Shown by hand over windows (M-n), it asks for room: the gap below grows until there is as much air over the icons as under them (`dock_room`), and shrinks when it goes (`yotland_dock`, hypr/hyprland.lua).
All of it moves on the dock's own spring.
No hairline at its edge, as the top has none. One between what stays and what is only open, in the ink of the ground at .3, .6 icons high; nothing right of it → no line. Icon = `dock`, air = `lift`; from one centre to
the next 1.55 icons; too many for the screen → all shrink. It follows Size, with the bar. `dms-design` writes its numbers at every start: change them here, not in the settings.
It stands on every empty workspace and goes once a window is open. Super+N turns it over on the workspace you are on, and there only (`pressDock` in dms-dock-wish.patch).
What stays, open or closed: `~/.config/yotland/dock.txt`, one program per line (name, id or window class), `#` = a note. `dms-design` makes it once from
`dms/dock.txt` or the old pins; right click (keep, remove) and dragging write it, a change by hand shows at once; session.json only mirrors it. Not installed = left out.
By hand: pick an icon up (8 px, no waiting) and the others make room, on the spring `fast`. Its middle left of the line = kept, there; right of it, or lifted 1.2 icons off the dock (it pales) = no longer kept:
it goes, or, while it runs, moves behind the line. An icon per window: a program's icons go together. The open ones keep the order of your hand until you log out. Where everything goes: `docklist.js › plan`, `tests/dock_test.py`.
What is open, `bars set open` (2026-12-27): `strength` = closed ones a little paler (`rest`), their colours stay; `line` = all in full
strength, a short line under the open ones in the ink of the ground. No dots.
One icon per window, an app's windows side by side, oldest first, so icons stay put when windows move. `bars set dock apps` = one per program.
There on an empty workspace, gone once it has a window (it then takes no space, so the gap below windows equals the one above);
push the bottom edge to see it. M-n turns it off.
Bar at the bottom too (`bars edge bottom`): the dock stands on it and slides away behind its line, never over the letters; no pushing then, the edge is the
bar's. The letters are measured at that edge, and the gap below windows is the one the top had.

Hover: a card with a small live picture and its title, over the icon: of that window, or with an icon per program of all its windows, the bright title the one the pointer is on. After 150 ms, glides from app to app, gone when the pointer leaves both (the air between icon and card counts as the card); the dock stays still. No window = only the name. Click = go there, middle click or × = close it. Three pictures a second, only
while it is open. `qml/Peek.qml` (knows nothing of the dock: `show([{ top, title, icon, shape }])`, `go`, `shut`), `Modules/Dock/DockPeek.qml` in dms-peek.patch.

## App icons
One program, one folder: `logos/` (`yot-logos`, README there). Runs on rebuild and when an app arrives.
- soft (default): no tiles. Each logo cut down to its mark, chroma held to one ceiling (OKLCH ≤ 0.14), black-and-white logos in paper or ink, box
  92% of the canvas ± weight so all look equally large. Drawn for dark and for light ground.
  Three colours or more are the logo itself (Calendar, Maps, Gmail): they stay, only softened, off a white disc if there is one.
- off: the apps' own icons.
- one colour, always made as well: tab strip, tray, notifications. Shaded where shown, in the ink of the letters beside it.
Source art stays on the machine; the repo holds the generator and the few one-colour logos Simple Icons lacks.

## Colour
- Apple's system colours are too bright. Reference = VS Code's UI colours, a little more pastel.
- Dark: accent blue #8fb1d9 · green #93c79c · terracotta #d9a07c · red #e09080. Light, the same hues darker: blue #4a76a8 · green #5f9e6e · terracotta #c0784f.
- Selection = neutral fill, not an accent fill. Accent marks focus, never a big surface.

## Colours from the wallpaper
Another wallpaper → `bin/glass-level follow` → everything below, live, nothing restarts. `term-colours fixed` = colours as drawn; `accent none|#rrggbb` = the one colour by hand.
- **Which hues** (`termcolours.hues`). As the eye names them: the picture's average counts as grey by `EYE` .7
  (brown leaves under a violet sky are green, grey hills blue), and a dark yellow is olive, so green (`named`). Order = area first, strength second. matugen 4 and wallust 3.5 say brown for the same picture.
- **Quiet** (`accent quiet`, the default since 2026-12-29; Settings › Colour): the shell is grey. Chosen rows, focus, switches, menu letters: neutral. The wallpaper shows in the terminal, in Vim and as the tab of a folder, nowhere else. `accent wall` = everywhere, as below. Zen's chosen suggestion is grey either way.
- **The one colour** (`lead`, `accent.json`): the hue that covers most; red only if there is nothing else. Folders, menu letters.
- **The shell** (`shell`, `dms-theme.json` = `dms/yotland-theme.json` + that colour, calmer): DMS reads it live and hands it on (bar, menus, GTK, Qt, Zen). Greys stay grey.
- **Vim** (`vim`, `vim.json`): strings, comments, selection, notes; the rest is grey. **The star** (`bin/yotland`): a picture of fine round dots with a soft shadow, from the top of the first line of words to the foot of the last; `--dots` = as characters (tmux, ssh); arms by turns in the light and the deep one of the terminal's two blues.
- **Terminal** (`ghostty/themes/wall-*`, `ghostty/now`). Red, green, yellow stay what they are (errors, diffs), leaning to the picture's own if it has one there. Blue, magenta, cyan = the picture's colours,
  clear of red and green, each in the slot it changes least; too few → the quiet opposite. No colour in the picture → greys, and a pale red, green, yellow.
- **Reads**: plain text ≥ 4.5:1 at the hardest 2 % of the blurred picture. Words in colour the same from the default glass up; clearer than that they are solved for 3.4:1 on what is usually behind them (`FEW`), else all of them end up white.
- Open terminals reload by signal, by name and by path, only those that listen already (`ghosttys`). No thumbnail yet → the file itself is measured. Not yet: VS Code, Emacs (own themes).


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
- **The line**: solid light … clear … solid dark, one slider, no separate blur. Clear = α 0 on every tier, only blur, on every picture; menus keep a trace (.12) so nested ones stand apart. α grows evenly to `MIDDLE` at .5; the reading floors come in from .5 and count in full from .75 (`held`). Blur brightness/contrast/vibrancy follow the slider in hyprland.lua and meet at 1.0 / 1.0 / .2 in the middle, so light ⇄ dark does not jump. Light glass brightens what is behind it (1.25) instead of painting it white.
- **Bar**: one ink for the whole bar, always (`bin/bar-ink`).

## Zen's bars

**Row**: the space's name, back, forward, 17 of air, tabs, `+`. Back and forward stand by the name in every arrangement (tabs at the side: at the end of its line) and
no longer in the address bar; there they come back only where the side is hidden or under 170 wide. Nowhere to go = faint. Every button 28, picture 16.
**Address bar**: reload, address, `⋯`. All extensions are behind `⋯`, 6 from the right edge; its last line is Zen's own menu. Pref `zz.ext.row` = `⋯` in the row, after `+`.
**New tab**: the page is free, the keyboard in the address bar; the command bar comes with the first letter or Ctrl+L. `zen/config.js › arrows, dots`, `tests/keys.py`.

## Files in colour
Quiet: grey folders, only the tab in the wallpaper's one colour. `accent wall`: folders and the sidebar's icons take it whole (`accent.json`, as the Super menu's letters; `accent none` = grey); folders 20 % calmer, being large. Text, glass and what is picked stay grey.
