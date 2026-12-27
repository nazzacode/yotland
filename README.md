<!-- WEBSITE: once the site has an address, put it here and take the comment signs away. It stands first in the row of badges.
<a href="https://ADDRESS-OF-THE-WEBSITE"><img src="docs/img/badge/website.svg" height="28" alt="Website"></a>
-->
<p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/img/logo-dark.svg"><img src="docs/img/logo-light.svg" height="72" alt="Yotland"></picture></p>

<h3 align="center">A beautiful computer.</h3>

<p align="center">A minimalist Linux operating system. Glass everywhere, even on the web.</p>

<p align="center">
<a href="docs/install.md"><img src="docs/img/badge/install.svg" height="28" alt="Install"></a>
<a href="docs/use.md"><img src="docs/img/badge/docs.svg" height="28" alt="Docs"></a>
<a href="docs/install.md"><img src="docs/img/badge/nixos.svg" height="28" alt="NixOS 26.11"></a>
<a href="LICENSE"><img src="docs/img/badge/licence.svg" height="28" alt="Licence: MIT"></a>
<a href="#alpha-version"><img src="docs/img/badge/alpha.svg" height="28" alt="Alpha version"></a>
</p>

![The menu opens over an editor and a web page. The keys o and l open a page of book covers as a tab; closing it brings the editor back.](docs/img/hero.webp)

<p align="center"><a href="docs/use.md">First ten minutes</a> · <a href="docs/change.md">Change it</a> · <a href="docs/generated/keys.md">Keys</a> · <a href="docs/generated/options.md">Options</a> · <a href="docs/fix.md">When it breaks</a> · <a href="docs/roadmap.md">Roadmap</a></p>

A custom Linux distribution: deterministic tiling, tab-based, keyboard-driven, AI native, one theme for every app and website. Built on [Hyprland](https://hyprland.org) and NixOS.

## Why I built it

Steve Jobs called the computer a bicycle for the mind. You sit on it all day, so it should be a beautiful one.

Some apps have glass. Then you open a website, and it is a solid box. Yotland makes the websites glass too. As far as I know, it is the first desktop that does.

I have been interested in operating systems and interfaces for close to a decade. I always wanted to build my own, and it was far too much work. AI made it possible. It isn't perfect yet.

> Linux is only free if your time has no value.
>
> Jamie Zawinski

With AI, now my time is free.

## Glass everywhere, websites included

<img src="docs/img/glass.webp" alt="The bar, an editor and a web page go from clear to dark and back over a bright wallpaper">

Bar, menus, tabs, terminal and websites share one glass.

- One level for the whole desktop. `Super+Alt+-` clearer, `Super+Alt+=` more tinted.
- The tint is calculated from the wallpaper, so text stays readable.
- Monochrome. The colour comes from the wallpaper.

## One design language

One font, one set of colours, sizes and shapes, in one file that every part of the desktop reads. Ask the AI for something new and it is built from the same parts, so it fits.

## Glass Mode

<a href="https://github.com/nazzacode/glass-mode"><img src="docs/img/glass-mode.webp" alt="A documentation page seen through dark glass"></a>

Turns websites into glass. A [browser extension for Zen](https://github.com/nazzacode/glass-mode), installed separately. It works in Zen; it is not possible in Chrome and untested in Firefox.

- Sites styled by hand: Gmail, Google Calendar, Spotify, WhatsApp, GitHub, Linear and more.
- Any other site: press one button and an AI writes the style and tests it.

## Web apps

Opens any website as its own app window, with its own icon, tab and key. [How to add one](docs/change.md#web-apps)

## One-colour logos

The logos of apps and websites in the tabs are redrawn in one colour. The shade follows light or dark, so they can always be read.

## Ask your computer

The whole system is text files, with instructions for AI agents. [AGENTS.md](AGENTS.md) tells your AI where things are and how to check a change.

## Parts of the desktop

Tabstack, Arpeggio, Wallpick and Glass Mode have their own pages and also work without Yotland.

<table>
<tr>
<td width="50%" valign="top"><a href="https://github.com/nazzacode/arpeggio"><img src="docs/img/arpeggio.webp" alt="A tap on Super opens a small menu of letters"></a><br><b><a href="https://github.com/nazzacode/arpeggio">Arpeggio</a></b><br>The letter menu. Tap <code>Super</code>, then a letter or two. It shows the direct key as you go.</td>
<td width="50%" valign="top"><a href="https://github.com/nazzacode/wallpick"><img src="docs/img/wallpick.webp" alt="Wallpapers on a tilted shelf, the middle one large"></a><br><b><a href="https://github.com/nazzacode/wallpick">Wallpick</a></b><br>The wallpaper manager. Pictures, films, moving patterns. <code>Super+W</code></td>
</tr>
<tr>
<td width="50%" valign="top"><a href="https://github.com/nazzacode/tabstack"><img src="docs/img/layout.webp" alt="Three tabs become columns, one joins the tabs next to it, and all become tabs again"></a><br><b><a href="https://github.com/nazzacode/tabstack">Tabstack</a></b><br>The windows. A new one opens as a tab, full size. Move it sideways and it is a column. Columns always fit the screen.</td>
<td width="50%" valign="top"><a href="docs/use.md#keys"><img src="docs/img/keys.webp" alt="The key sheet: a table of go, move and rearrange, then the single keys by group"></a><br><b>Keyboard shortcuts</b><br><code>Super</code> goes, <code>Super+Shift</code> moves. The same for windows, workspaces and monitors. <code>Super+/</code> shows them all.</td>
</tr>
</table>

The films were made in a virtual machine without a graphics card, slowed down for recording, so they say nothing about speed.

## One setup, several computers

- Change it once and every machine follows.
- A bad update? Pick the version before it when the computer starts.
- If the config breaks, the last version that loaded keeps running, and a notification names the error. [When it breaks](docs/fix.md)

## Alpha version

Expect bugs. I use Yotland every day on a desktop and a laptop, but the public version has only been tested in virtual machines. [Report problems on GitHub](https://github.com/nazzacode/yotland/issues).

## Install

**Try it in a virtual machine.** On any x86_64 Linux with Nix and flakes:

```sh
nix run github:nazzacode/yotland#vm
```

The virtual machine draws on the CPU: no blur, no animation, a still wallpaper. The first run downloads about 3 GB and compiles four small programs.

**Start it from a USB stick.** It shows the glass and changes nothing on your disk. [Boot the ISO](docs/install.md#3-boot-the-iso)

**Add it to NixOS 26.11,** with flakes:

```nix
# flake.nix
inputs.yotland.url = "github:nazzacode/yotland";

# configuration.nix, with yotland.nixosModules.default in your modules
yotland = {
  enable = true;
  user = "you";
  host = { keyboard = "us"; profile = "light"; };  # "full" on a discrete GPU
};
```

Rebuild, log out, choose Yotland, tap `Super`. [Full instructions](docs/install.md)

Every part has its own switch: `yotland.bar.enable = false;` keeps your own bar. [Only some of it](docs/change.md#only-some-of-it)

Not on NixOS: Tabstack, Arpeggio and Wallpick each work alone, on other distributions too.

## Later: a headset

Glass must stay readable over anything, windows must be reachable from the keyboard alone, and the interface must stay small: the same three things a headset needs, where there is no monitor edge, a mouse is awkward, and every window floats over the world. Yotland is where I work those out on a flat screen first.

## Taking part

What comes next is on the [roadmap](docs/roadmap.md). To work on it: [CONTRIBUTING](.github/CONTRIBUTING.md). Everything the desktop runs is in [`desktop/`](desktop), the NixOS options are in [`modules/`](modules).

## Credits

The window model owes most to i3's tabbed layout, PaperWM and niri. The leader comes from Emacs which-key and Spacemacs.

[Hyprland](https://github.com/hyprwm/Hyprland), [Dux](https://github.com/duxlabs-dev/dux-shell) (DankMaterialShell until 2.0), [Quickshell](https://quickshell.org), [hyprglass](https://github.com/hyprnux/hyprglass), [hypr-glass-tabs](https://github.com/EwhenJoo/hypr-glass-tabs), [mpvpaper](https://github.com/GhostNaN/mpvpaper), [neowall](https://github.com/1ay1/neowall), [Ghostty](https://ghostty.org), [keyd](https://github.com/rvaiya/keyd), [Simple Icons](https://simpleicons.org).

MIT, except where [THIRD-PARTY.md](THIRD-PARTY.md) says otherwise. Not affiliated with or endorsed by the NixOS Foundation or any project above. NixOS is a trademark of the NixOS Foundation.

<p align="center">Made by <a href="https://x.com/nazzasharp">Nazza</a></p>
