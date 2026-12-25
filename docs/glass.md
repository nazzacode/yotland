# Glass

Option: `yotland.glass.enable`. Files: `hypr/glass.lua`, `bin/glass-level`, `design/`.

Two Hyprland plugins draw it: [hyprglass](https://github.com/hyprnux/hyprglass) for the bar and its popups, [hypr-glass-tabs](https://github.com/EwhenJoo/hypr-glass-tabs), patched, for the tab strip. The rest is Hyprland's own blur behind windows that are transparent, such as the terminal.

One level for everything: `Super+Alt+-` clearer, `Super+Alt+=` more tinted, `Super+Alt+0` back. There is a slider in the control centre too.

The opacity is computed from contrast. `design/legibility.py` measures the wallpapers after blur and finds the least tint at which text still reaches its contrast target. [`design/SPEC.md`](../design/SPEC.md) has the reasoning.

## How much GPU

`yotland.host.profile`:

| Profile | Blur | Shadows, animation | For |
|---|---|---|---|
| `full` | three passes | yes | a discrete GPU |
| `light` | two passes | animation only | integrated graphics |
| `software` | none | none | virtual machines |

Websites are not glass by default. That is a browser extension, [Glass Mode](https://github.com/nazzacode/glass-mode), for Firefox and Zen.

Plugins are loaded once per session. After you turn this option on or off, log out and in.
