<!-- film 1, hero, directly under the title: docs/img/hero.webp -->

# Yotland

A Linux desktop driven from the keyboard, with tabs instead of tiles, and glass. Built on [Hyprland](https://hyprland.org) and NixOS.

[Install](docs/install.md) · [Use](docs/use.md) · [Change](docs/change.md) · [When it breaks](docs/fix.md) · [Keys](docs/generated/keys.md) · [Options](docs/generated/options.md)

Status: early. It is one person's daily desktop, opened up. That desktop runs on two machines; this packaged version has so far run only in virtual machines.

## Try it

With Nix and flakes, on any x86_64 Linux:

```sh
nix run github:nazzacode/yotland#vm
```

The virtual machine draws on the CPU: no blur, no animation, a still wallpaper. To see the glass, [boot the ISO](docs/install.md#3-boot-the-iso) or install it. The first run downloads about 3 GB and compiles four small programs.

## What it does

- Windows: a new window opens as a tab on the one you are in, and nothing on screen moves. Move a tab sideways and it becomes a column. Columns always fit the screen. The layout is [Colonnade](https://github.com/nazzacode/colonnade).

<!-- film 2: tabs to columns and back: docs/img/layout.webp -->

- Keys: `Super` goes, `Super+Shift` moves. That holds for windows, workspaces and monitors. `Super+/` shows them all.
- Menu: tap `Super` and type a few letters for everything else. It shows the direct key as you go. This is [Arpeggio](https://github.com/nazzacode/arpeggio).

<!-- film 3: tap Super, o, b: docs/img/leader.webp -->

- Glass: bar, popups, tabs and terminal share one level, on `Super+Alt+-` and `Super+Alt+=`. The tint is computed from text contrast against a set of sample wallpapers.

<!-- film 4: the glass level from clear to solid: docs/img/glass.webp -->

- Wallpaper: pictures, videos and shaders on one shelf, on `Super+W`. This is [Wallpick](https://github.com/nazzacode/wallpick).
- Staying up: if the config breaks, the last version that loaded keeps running and a notification names the error. [When it breaks](docs/fix.md)

## Install

You need NixOS 26.11 with flakes.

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

Not on NixOS: Colonnade, Arpeggio and Wallpick each work alone, on other distributions too.

## Why

I wanted a desktop that would survive the move to a headset. In AR there is no monitor edge, a mouse is awkward, and every window floats over the world. So windows must be reachable from the keyboard alone, the interface must stay small, and glass must stay readable over whatever is behind it. Yotland is where I work those out on a flat screen first. The window model owes most to i3's tabbed layout, PaperWM and niri. The leader comes from Emacs which-key and Spacemacs.

## Credits

[Hyprland](https://github.com/hyprwm/Hyprland), [Dux](https://github.com/duxlabs-dev/dux-shell) (DankMaterialShell until 2.0), [Quickshell](https://quickshell.org), [hyprglass](https://github.com/hyprnux/hyprglass), [hypr-glass-tabs](https://github.com/EwhenJoo/hypr-glass-tabs), [mpvpaper](https://github.com/GhostNaN/mpvpaper), [neowall](https://github.com/1ay1/neowall), [Ghostty](https://ghostty.org), [keyd](https://github.com/rvaiya/keyd), [Simple Icons](https://simpleicons.org).

MIT, except where [THIRD-PARTY.md](THIRD-PARTY.md) says otherwise. Not affiliated with or endorsed by the NixOS Foundation or any project above. NixOS is a trademark of the NixOS Foundation.
