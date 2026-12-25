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
| radius | 12    | corner radius: windows, popouts, pills         | DMS `cornerRadius`, hypr `rounding`        |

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
- **Consumers** (bin/glass-level writes all on every L change): ghostty themes bg + opacity (body; live via SIGUSR2), Zen sidebar `yotland-glass.css` in profile chrome/ (label; Zen restart). Recalibrate after wallpaper changes: `nix-shell -p "python3.withPackages(p:[p.numpy p.pillow])" --run "python3 legibility.py walls <frames>.png"`.
