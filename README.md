# YOTLAND

**A Linux desktop made of tabs and glass.**

Yotland: Year Of The Linux And NixOS Desktop.

[![ci](https://github.com/nazzacode/yotland/actions/workflows/ci.yml/badge.svg)](https://github.com/nazzacode/yotland/actions/workflows/ci.yml)
[![licence: MIT](https://img.shields.io/badge/licence-MIT-444)](LICENSE)
[![NixOS 26.11](https://img.shields.io/badge/NixOS-26.11-444)](docs/install.md)

[Install](docs/install.md) · [Use](docs/use.md) · [Change](docs/change.md) · [Keys](docs/generated/keys.md) · [Options](docs/generated/options.md) · [When it breaks](docs/fix.md) · [Roadmap](docs/roadmap.md)

![The menu opens over an editor and a web page. The keys o and l open a page of book covers as a tab; closing it brings the editor back.](docs/img/hero.webp)

I have always used Windows and Linux, and was a big xmonad fan. I wanted a desktop that is beautiful, works, and leaves me alone.

Built on [Hyprland](https://hyprland.org) and NixOS. Early: one person's daily desktop on two machines. This packaged version has so far run only in virtual machines.

- **Nothing shrinks.** A new window opens as a tab over the last one, full size. It becomes a column only when you move it.
- **Glass you can read through.** Bar, menus, tabs, terminal and web pages are one material, and the tint is worked out so that text stays legible over any wallpaper.
- **Several computers, one config.** Change it once and every machine follows. If an update is bad, the version before is one choice at boot.
- **Few keys.** `Super` goes, `Super+Shift` moves, and a tap on `Super` shows the rest.
- **You see where you are.** Every workspace stays in the bar.
- **Change it by asking.** The whole desktop is text. [AGENTS.md](AGENTS.md) tells your AI where things are and how to check a change.

## Try it

With Nix and flakes, on any x86_64 Linux:

```sh
nix run github:nazzacode/yotland#vm
```

The virtual machine draws on the CPU: no blur, no animation, a still wallpaper. To see the glass, [start it from a USB stick](docs/install.md#3-from-a-usb-stick), which changes nothing on the computer. The first run downloads about 3 GB and compiles four small programs.

## The parts

Tabstack, Arpeggio, Wallpick and Glass Mode have their own pages and also work without Yotland.

<table>
<tr>
<td width="50%" valign="top"><a href="https://github.com/nazzacode/tabstack"><img src="docs/img/layout.webp" alt="Three tabs become columns, one joins the tabs next to it, and all become tabs again"></a><br><b><a href="https://github.com/nazzacode/tabstack">Tabstack</a></b>, windows<br>A new window opens as a tab. Move it sideways and it becomes a column. Columns always fit the screen.</td>
<td width="50%" valign="top"><a href="https://github.com/nazzacode/arpeggio"><img src="docs/img/arpeggio.webp" alt="A tap on Super opens a small menu of letters"></a><br><b><a href="https://github.com/nazzacode/arpeggio">Arpeggio</a></b>, menu<br>Tap <code>Super</code>, then a letter or two. It shows the direct key as you go.</td>
</tr>
<tr>
<td valign="top"><a href="https://github.com/nazzacode/wallpick"><img src="docs/img/wallpick.webp" alt="Wallpapers on a tilted shelf, the middle one large"></a><br><b><a href="https://github.com/nazzacode/wallpick">Wallpick</a></b>, wallpaper<br>Pictures, videos and shaders on one shelf. <code>Super+W</code></td>
<td valign="top"><img src="docs/img/glass.webp" alt="The bar, an editor and a web page go from clear to dark and back over a bright wallpaper"><br><b>Glass</b><br>Bar, popups, tabs and terminal share one level. The tint is worked out so that text stays readable. <code>Super+Alt+-</code> <code>Super+Alt+=</code></td>
</tr>
<tr>
<td valign="top"><a href="https://github.com/nazzacode/glass-mode"><img src="docs/img/glass-mode.webp" alt="A documentation page seen through dark glass"></a><br><b><a href="https://github.com/nazzacode/glass-mode">Glass Mode</a></b>, web pages<br>The same glass inside the Zen browser. A separate extension.</td>
<td valign="top"><a href="docs/use.md#keys"><img src="docs/img/keys.webp" alt="The key sheet: a table of go, move and rearrange, then the single keys by group"></a><br><b>Keys</b><br><code>Super</code> goes, <code>Super+Shift</code> moves. For windows, workspaces and monitors alike. <code>Super+/</code> shows them all.</td>
</tr>
</table>

And if the config breaks, the last version that loaded keeps running, and a notification names the error. [When it breaks](docs/fix.md)

The films were made in a virtual machine without a graphics card, slowed down for recording, so they say nothing about speed.

## Install

Without NixOS: [make a USB stick](docs/install.md#3-from-a-usb-stick), start from it, and click "Install". It takes one whole disk and asks before it does.

With NixOS 26.11:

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

## Why

I always wanted to build my own operating system. I had the whole picture, and it was far too much work.

> Linux is only free if your time has no value.
>
> Jamie Zawinski

With AI, now my time is free. Linux always gave me more freedom than a Mac, with trade-offs. I love tinkering with my operating system anyway, so there are almost none left.

It is also practice for a headset. In AR there is no monitor edge, a mouse is awkward, and every window floats over the world. So windows must be reachable from the keyboard alone, the interface must stay small, and glass must stay readable over whatever is behind it. Yotland is where I work those out on a flat screen first.

The window model owes most to i3's tabbed layout, PaperWM and niri. The leader comes from Emacs which-key and Spacemacs.

## Taking part

What comes next is on the [roadmap](docs/roadmap.md). To work on it: [CONTRIBUTING](.github/CONTRIBUTING.md). Everything the desktop runs is in [`desktop/`](desktop), the NixOS options are in [`modules/`](modules).

## Credits

[Hyprland](https://github.com/hyprwm/Hyprland), [Dux](https://github.com/duxlabs-dev/dux-shell) (DankMaterialShell until 2.0), [Quickshell](https://quickshell.org), [hyprglass](https://github.com/hyprnux/hyprglass), [hypr-glass-tabs](https://github.com/EwhenJoo/hypr-glass-tabs), [mpvpaper](https://github.com/GhostNaN/mpvpaper), [neowall](https://github.com/1ay1/neowall), [Ghostty](https://ghostty.org), [keyd](https://github.com/rvaiya/keyd), [Simple Icons](https://simpleicons.org).

MIT, except where [THIRD-PARTY.md](THIRD-PARTY.md) says otherwise. Not affiliated with or endorsed by the NixOS Foundation or any project above. NixOS is a trademark of the NixOS Foundation.
