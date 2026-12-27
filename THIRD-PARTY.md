# Third-party notices

## In this repository

| What | From | Licence |
|---|---|---|
| `pkgs/patches/hyprland-lua-layout-resize.patch` | [Hyprland](https://github.com/hyprwm/Hyprland), copyright 2022–2026 vaxerski | BSD-3-Clause, below |
| `pkgs/patches/dms-*.patch`, `dms/settings.json` | [Dux Modular Shell](https://github.com/duxlabs-dev/dux-shell), named DankMaterialShell in the 1.6.2 used here, copyright 2025 Avenge Media LLC | MIT, same text as [LICENSE](LICENSE) |
| `pkgs/patches/glass-tabs-yotland.patch` | [hypr-glass-tabs](https://github.com/EwhenJoo/hypr-glass-tabs), copyright 2026 EwhenJoo | MIT, same text |
| `desktop/logos/own/openai.svg`, `grok.svg` | [Lobe Icons](https://github.com/lobehub/lobe-icons), copyright 2023 LobeHub | MIT, same text |
| `docs/img/hero.webp`, `layout.webp`: the photograph of the Xerox Star | [vonguard](https://commons.wikimedia.org/wiki/File:Xerox_Star_8010_(2).jpg), part of a filmed Wikipedia page | [CC BY-SA 2.0](https://creativecommons.org/licenses/by-sa/2.0/) |
| `docs/img/glass-mode.webp`: the window of Chartres | [PtrQs](https://commons.wikimedia.org/wiki/File:Chartres_RosetteNord_121_DSC08241.jpg), part of a filmed Wikipedia page | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) |
| the Wikipedia text in those three | its authors: [Xerox Star](https://en.wikipedia.org/wiki/Xerox_Star), [Stained glass](https://en.wikipedia.org/wiki/Stained_glass) | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) |
| `desktop/logos/own/vscode.svg` | [Codicons](https://github.com/microsoft/vscode-codicons), Microsoft | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |

`desktop/logos/own/` also holds redrawn marks of Luma, Onshape, Power Thesaurus and Readwise. These, and the logos fetched from Simple Icons, are trademarks of their owners. They are here to name the app a tab belongs to and imply no endorsement. If yours is here and you want it gone, open an issue.

`desktop/wallpapers/aurora.jpg` is one frame of `desktop/wallpick/shaders/aurora.glsl`. The four shaders there were written for Yotland and are MIT like the rest.

## Fetched when you build, not in this repository

| What | Licence |
|---|---|
| Hyprland, hyprglass (copyright 2025 Jeremy Trufier) | BSD-3-Clause |
| Dux 1.6.2 (DankMaterialShell), its plugins, hypr-glass-tabs, neowall, Ghostty, keyd, fuzzel | MIT |
| Tabstack, Wallpick: Yotland's own parts, each in its own repository | MIT |
| Quickshell | LGPL-3.0 |
| mpvpaper, greetd, tuigreet, Nautilus | GPL-3.0 |
| actkbd | GPL-2.0 |
| ffmpeg | LGPL-2.1 or later and GPL parts |
| Simple Icons | CC0-1.0 |
| Adwaita icons | CC BY-SA 3.0 or LGPL-3.0 |
| Radio Canada, Schibsted Grotesk, Hanken Grotesk, Atkinson Hyperlegible Next, Instrument Sans, Golos Text, Onest, Inter, JetBrains Mono | OFL-1.1 |
| Lucide icons | ISC |
| potrace | GPL-2.0 or later |

An ISO or VM image contains these as binaries. Whoever hands one out must offer the matching source for the GPL and LGPL programs. The flake lock names every source exactly, and `nix build --inputs-from . nixpkgs#mpvpaper.src` fetches one.

## BSD-3-Clause, Hyprland

```
BSD 3-Clause License

Copyright (c) 2022-2026, vaxerski
All rights reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met:

1. Redistributions of source code must retain the above copyright notice, this
   list of conditions and the following disclaimer.

2. Redistributions in binary form must reproduce the above copyright notice,
   this list of conditions and the following disclaimer in the documentation
   and/or other materials provided with the distribution.

3. Neither the name of the copyright holder nor the names of its
   contributors may be used to endorse or promote products derived from
   this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE
FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER
CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

```
