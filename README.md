<!-- GIF 1, hero, 10–15 s: two thirds terminal tabs, one third web app; tap Super, type, a window opens. docs/img/hero.gif -->

# Yotland

A Linux desktop driven from the keyboard, with tabs instead of tiles and glass that stays readable. Built on [Hyprland](https://hyprland.org) and NixOS.

[Install](docs/install.md) · [Keys](docs/keys.md) · [Options](docs/generated/options.md) · [How it fits together](docs/architecture.md) · [Known limits](docs/limits.md)

Status: early. It is one person's daily desktop, opened up. That desktop runs on two machines; this packaged version has so far run only in virtual machines.

## Try it

```sh
nix run github:nazzacode/yotland#vm
```

That is a virtual machine that draws on the CPU: no blur, no animation, a still wallpaper. Everything else is there. For the glass, [boot the ISO](docs/install.md#3-boot-the-iso) or install it. The first run compiles Hyprland, which takes a while.

## What it does

### Windows

- A new window opens as a tab on the one you are in. Nothing on screen moves.
- Move a tab sideways and it becomes a column. Columns and rows are weighted and always fit the screen. The layout is called Colonnade and is one Lua file.
- A floating scratch layer has five slots that tile together, and a drop-down terminal.
- A video can go fullscreen inside its own tile.

<!-- GIF 2, 6–10 s: tabs to columns and back. docs/img/layout.gif -->

[Layout, tabs and tab logos](docs/layout.md)

### Keys

- One rule: `Super` goes, `Super+Shift` moves. It holds for windows, tabs, workspaces and monitors.
- Tap `Super` and type a few letters for everything else. The menu shows the direct key as you go. This is [Arpeggio](https://github.com/nazzacode/arpeggio), after Emacs which-key.
- Every binding is a row in one table. The key sheet on `Super+/` and [the docs](docs/generated/keys.md) are generated from it.

<!-- GIF 3, 6–10 s: tap Super, o, b. docs/img/leader.gif -->

[Leader](docs/leader.md)

### Glass

- Bar, popups, tabs and terminal share one glass level. `Super+Alt+-` makes all of it clearer, `Super+Alt+=` more tinted.
- The tint is computed from text contrast against the wallpapers, so clear glass is still readable.
- Dark and light on one key.

<!-- GIF 4, 6–10 s: the glass level from clear to solid. docs/img/glass.gif -->

[Glass](docs/glass.md) · [Bar](docs/bar.md) · [Wallpaper](docs/wallpaper.md) · [Web apps](docs/webapps.md)

### Staying up

- A mistake in the config cannot lock you out. The last version that loaded keeps running and a notification names the error.
- After a crash you come back to your own desktop, not to safe mode.
- Rescue keys work while the compositor hangs.

[When it breaks](docs/rescue.md)

## Install

NixOS 26.05 with flakes:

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

Rebuild, log out, choose Yotland. Tap `Super`. [Full instructions](docs/install.md)

Every part has its own switch, so you can leave some out ([only the layout](docs/layout.md)):

```nix
yotland.enable = true;
yotland.bar.enable = false;       # keep your own bar
yotland.wallpaper.enable = false;
```

Not on NixOS: `hypr/colonnade.lua` and `hypr/keys.lua` have no Nix in them and load from any Hyprland 0.56 Lua config.

## Why

I wanted a desktop that would survive the move to a headset. In AR there is no monitor edge, a mouse is awkward, and every window floats over the world. So windows must be reachable from the keyboard alone, the interface must stay small, and glass must stay readable over whatever is behind it. Yotland is where I work those out on a flat screen first. The window model owes most to i3's tabbed layout, PaperWM and niri. The leader comes from Emacs which-key and Spacemacs.

## Credits

[Hyprland](https://github.com/hyprwm/Hyprland), [DankMaterialShell](https://github.com/AvengeMedia/DankMaterialShell), [Quickshell](https://quickshell.org), [hyprglass](https://github.com/hyprnux/hyprglass), [hypr-glass-tabs](https://github.com/EwhenJoo/hypr-glass-tabs), [mpvpaper](https://github.com/GhostNaN/mpvpaper), [neowall](https://github.com/1ay1/neowall), [Ghostty](https://ghostty.org), [keyd](https://github.com/rvaiya/keyd), [Simple Icons](https://simpleicons.org).

MIT, except where [THIRD-PARTY.md](THIRD-PARTY.md) says otherwise. Not affiliated with or endorsed by the NixOS Foundation or any project above. NixOS is a trademark of the NixOS Foundation.
