# Yotland design spec

Apple Liquid Glass, a notch **tighter** than Apple: less padding, same legibility.
Colour = DMS theme (`dms/yotland-theme.json` → `~/.cache/DankMaterialShell/dms-colors.json`).
Size = `tokens.json` (this dir). One number, one place; nothing downstream hardcodes it.

## Tokens (logical px)

| token  | value | meaning                                        | consumers                                  |
|--------|-------|------------------------------------------------|--------------------------------------------|
| pill   | 35    | bar widget pill height = window tab height     | DMS `innerPadding`, groupbar `height`      |
| text   | 18    | UI text: bar pill labels = tab titles          | DMS `fontScale`, groupbar/glass-tabs font  |
| pad    | 6     | horizontal padding inside a pill               | DMS `widgetPadding`                        |
| gap    | 4     | space between pills / bar ↔ screen edge        | DMS `spacing`                              |
| radius | 8     | corner radius: windows, popouts, pills         | DMS `cornerRadius`, hypr `rounding`        |
| font   | Radio Canada | UI family: DMS, window tabs                    | DMS `fontFamily`, groupbar, glass-tabs, `fonts.packages` (rebuild) |

## Rules
- text = VSCode tab text (13 css px × 1.2^window.zoomLevel 1.75 ≈ 18): the reference size.
- pill : text ≈ 2 : 1 (tight, Apple menubar ≈ 1.85). Change one → change the other.
- Accent only for focus/selection; large fills neutral glass, text near-opaque.
- Tabs and bar pills read as one family: same height, font, radius.

## Plumbing
- **hypr**: `hypr/design.lua` parses tokens.json → `hyprland.lua`, `glass.lua`. Live (reload).
- **DMS**: `bin/dms-design` writes tokens into mutable `~/.config/DankMaterialShell/settings.json`
  (DMS watches it → live). Runs at Hyprland start before `dms run`; run by hand after editing tokens.
  DMS maths (Theme.qml, 1.6.2): pill = snapEven(26 + 0.6·innerPadding); bar text = round(12·fontScale).
- **glass-tabs**: font size baked at build (`pkgs/hypr-glass-tabs.nix` reads tokens.json) → rebuild.

- **Fresh machine**: no settings.json → `dms-design` starts from `dms/settings.default.json`. Changed the bar in
  DMS's own settings and want it everywhere: `dms-design save`, commit. An existing settings.json is never replaced.
- **DMS QML**: `pkgs/patches/dms-*.patch`, order in `modules/desktops/hyprland.nix` (calm → bar-plain → icons last).

## Surfaces
One base, one step up. Every window DMS draws (settings, control centre, popups, launcher, notifications):
- base = `surfaceContainer` at popupTransparency, on blurred wallpaper.
- card, field, tile = `surfaceContainerHigh` at 50% (`foregroundLayerTransparency`). Was opaque: cards cover most of the
  settings window, so it read as flat grey #2c2c2e beside popups at #1d1d1e.
- selected row = text colour at 10% (dark) / 8% (light); hover 5%. No outlines, no accent fills. Accent = an icon that is on, focus.
- Tint also needs hyprglass: `glass.lua` matches layer names exactly; a popup missing from its list gets blur only and looks lighter.

## Top bar: pills | plain
`bars style [pills|plain|toggle]` (M-S-p), kept in `~/.local/state/yotland/bar-style`. Plain = text, hairlines between groups,
no fills, no blur. Text on bare wallpaper is not legible, so a black gradient dims it: strength solved by legibility.py for ink
#f2f2f5 at Lc 60 over the envelope's bright end (.42). Light ink in both modes: dark ink would need a white slab.

Pills and dock: the glass level sets the fill, `Theme.pillAlpha` adds a backing (dark .22, light .30), ink #f2f2f5 in dark.
Idle workspace numbers = ink at 80%: Lc ≥ 45 over B 227 at glass level .18, active ≈ 64 + bar. Light mode still falls short over
the darkest wallpaper (Lc ≈ 31 idle, 39 active): § Legibility, clear light glass. All labels share one baseline; markers hang below.

## Dock
One more pill: slab 36 (icon 28 + 2·4), pill outline, in both bar styles, 9px from the screen edge, windows 1.5px + gap away, as at the top.
Before: slab 48, 1px from the edge, and DMS reserves 1px less than it draws, so a window overlapped it at gap 0.

## Icons
`yot-icons [glass|colour|tint|off]`: canvas 256, tile 232, corner 23%, loose logos at 64% ± weight. Runs on rebuild (`home/icons.nix`).
In the dock, glass drops the tile: bare logo ≈ 22px, the pill is already the glass. Source art stays on the machine; the repo holds only the generator.

## Colour direction
- Pastel, sampled from VS Code's UI colours and nudged softer. Dark: accent #8fb1d9 · green #93c79c · terracotta #d9a07c · red #e09080. Light: same hues, darker.
- Selection = neutral fill (fg @ 7–9%). Accent marks focus, never a large surface.

## Legibility: glass is solved, not tuned
Theory, code `legibility.py`, data `backdrop.json`:
- **Seen backdrop** E = c + (1−α)·B. B = wallpaper after Hyprland blur (grey level), α = tint alpha, c = light the tint adds.
- **Legible** ⇔ APCA Lc(text, E) ≥ target at the backdrop's *worst* end: dark text vs darkest B, light text vs brightest.
- **Target** by role, moved by the glass slider L: body 75 / label 60 at L=.5, ±15 at L=0|1 (APCA levels: 60 = min for labels, 75 = body, 90 = fluent).
- **Clearest glass** = least α that passes: α = (E* − B)/(T − B). T = frost #ececee (light) / smoke #1e1e1e (dark). E* = grey where text just hits target.
- **Envelope** B ∈ [18, 227] = 22 sample wallpapers through the blur (p5 of day clips, p95 of all). Night clips (europe, antarctica, earth-iss) are out of light-mode's envelope: frost there reads ≈ Lc 57.
- **Consequence**: light mode + dark text cannot be clear glass on these wallpapers (dark B). It's frost (α ≈ .7–.85) or illegible. A thin white veil (α .2–.5) = *fog*: neither glass nor paper, low Lc and milky. Avoid the fog band.
- **Renderer trap**: ghostty `alpha-blending = linear-corrected` premultiplies in linear light; Hyprland blends sRGB → a light tint adds ~1.8× the light (#e4e4e8 @ .34 added 141, not 78 → bright wallpaper clipped to white). `paint(linear=True)` requests the colour that lands as T.
- **Blur contrast can't fix it**: Hyprland `blur:contrast` gain keeps 0 at 0; solved α unchanged for k .89 → .55.
- **Tiers** (2026-12-25): `tiers(mode, L)` gives one α each for sidebar, content, popover. Bar + dock + Zen sidebar + page sidebar = sidebar; terminal + page = content; popups + page menus = popover. Pages follow within 1 s. `zen/tests/balance.py` measures the spread.
- **Consumers** (bin/glass-level writes all on every L change): ghostty themes bg + opacity (body; live via SIGUSR2), Zen sidebar `yotland-glass.css` in profile chrome/ (label; Zen restart). Recalibrate after wallpaper changes: `nix-shell -p "python3.withPackages(p:[p.numpy p.pillow])" --run "python3 legibility.py walls <frames>.png"`.
