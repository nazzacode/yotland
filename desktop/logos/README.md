# Logos

Every program brings its own icon: big, small, round, square, loud. Yotland draws them all again so that they look like one set.

- **Dock and launcher:** each logo without its tile, its colours held back, all of the same visual size, once for dark and once for light.
- **Tab strip, top bar, notifications:** the same logo in one colour, shaded like the letters beside it.

It happens by itself, after every rebuild and whenever an app is installed. Only what is new gets drawn, in about a second.

## Commands

| | |
|---|---|
| `yot-logos` | draw what is missing |
| `yot-logos find spotify` | which logo an app gets, and why |
| `yot-logos add NAME FILE` | make a one-colour logo from a picture |
| `yot-logos sheet out.png` | all logos in one picture |
| `yot-logos soft` / `off` | our look / the apps' own icons (also in the menu, under app icons) |

`letter` and `png` are for web apps: a letter for a site without a picture, and any picture as a PNG.

## Where a one-colour logo comes from

The first of these that has it:

1. the app itself, if it brings a one-colour icon
2. `~/.config/yotland/logos/`: yours, then `own/`: the few we made
3. [Simple Icons](https://simpleicons.org): about 3,400 brands
4. cut out of the app's normal icon

## Add a logo

    yot-logos find luma
    yot-logos add luma ~/Downloads/luma.png

A plain SVG is kept as it is. Any other picture is cut out of its background and traced. The result is
`~/.config/yotland/logos/luma.svg`, in use at once; the tab strip shows it after its next reload.

If the logo exists under another name, no picture is needed: `names.json` holds those, for example `"chatgpt": "openai"`. Missing one? Send it.

## What is where

| | |
|---|---|
| `pkgs/yot-logos.py` | the program |
| `names.json` | app → logo, where the two names differ. The tab strip reads it too |
| `own/` | our own one-colour logos |
| `pkgs/simple-icons.nix` | Simple Icons, a fixed version |
| `letter.svg` | the letter tile |
| `pkgs/yot-logos.nix`, `modules/bar.nix` | the package; when it runs |
| `tests/logos_test.py` | the test |

The shading happens where a logo is shown, because it follows the wallpaper: `InkMark.qml` in the shell, `pkgs/patches/glass-tabs-yotland.patch` in
the tab strip. Titles and rules of the tabs are in `desktop/hypr/tab-icons.lua`. The pictures are kept in `~/.local/state/yotland/icons/`.

## Sources

Simple Icons: CC0. `openai`, `grok`: @lobehub/icons-static-svg (MIT). `vscode`: @vscode/codicons (CC-BY-4.0). `onshape`, `readwise-reader`,
`power-thesaurus`: traced from the sites' icons. `luma`: drawn by hand. Logos belong to their owners. The coloured icons are made
from what is installed on the machine and are not in this folder.
