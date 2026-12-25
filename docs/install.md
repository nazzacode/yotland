# Install

Three ways, from least to most commitment. All are x86_64 only.

## 1. Try it in a window

On any Linux with Nix and flakes:

```sh
nix run github:nazzacode/yotland#vm
```

User `yotland`, password `yotland`. It logs in by itself. The virtual machine draws on the CPU, so there is no blur and no animation, and the wallpaper is one still frame. You see the layout, the bar, the keys and the leader. You do not see the glass.

To see a slow version of it anyway, build the VM from a clone with `yotland.host.profile = "light"` in `tests/guest.nix`.

The first run compiles Hyprland, which takes from 15 minutes to an hour. See [limits](limits.md).

`Super` often belongs to the desktop you run the window on. In QEMU, `Ctrl+Alt+G` gives the keyboard to the guest and takes it back.

## 2. Add it to NixOS

Needs NixOS 26.05 with flakes.

```nix
# flake.nix
{
  inputs.yotland.url = "github:nazzacode/yotland";

  outputs = { yotland, ... }: {
    nixosConfigurations.box = yotland.inputs.nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [ yotland.nixosModules.default ./configuration.nix ];
    };
  };
}
```

```nix
# configuration.nix
yotland = {
  enable = true;
  user = "you";                 # must exist in users.users
  host = {
    keyboard = "us";
    scale = 1.25;               # or "auto"
    profile = "light";          # integrated graphics; "full" for a discrete GPU
  };
};
```

`sudo nixos-rebuild switch --flake .`, log out, choose Yotland. Tap `Super` for the menu, press `Super+/` for the keys.

A complete example is in [`examples/minimal`](../examples/minimal/configuration.nix). If you already use Home Manager, import `nixosModules.withoutHomeManager` next to your own Home Manager module instead of `default`.

If you already run GDM, SDDM, LightDM or ly, it stays. If not, you get a text login screen.

What it writes in your home:

| File | Kind |
|---|---|
| `~/.config/hypr/hyprland.lua` | link to Yotland's config |
| `~/.config/ghostty/config` | link |
| `~/.config/ghostty/themes/yotland-*` | copied once, then changed by the glass level |
| `~/.config/DankMaterialShell/*.json` | copied once, then yours |

A file that is in the way is renamed to `*.before-yotland`.

## 3. Boot the ISO

```sh
nix build github:nazzacode/yotland#iso    # result/iso/yotland-x86_64-linux.iso
```

Write it to a stick and boot. It is a live session on your GPU, so this is the way to see the glass without installing. Secure Boot must be off.

To install from it: partition, format and mount your disks at `/mnt` as in the [NixOS manual](https://nixos.org/manual/nixos/stable/#sec-installation-manual-partitioning), connect to the network, then

```sh
sudo yotland-install
```

It asks five things, writes `/mnt/etc/nixos`, shows you the result and asks again before it installs. It never partitions or formats.

## Update

```sh
nix flake update yotland && sudo nixos-rebuild switch --flake .
```

Something wrong: `sudo nixos-rebuild switch --rollback`, or pick the previous entry in the boot menu.

## Remove

Set `yotland.enable = false` and rebuild. Delete `~/.config/DankMaterialShell` and `~/.config/ghostty/themes/yotland-*` if you want nothing left.
