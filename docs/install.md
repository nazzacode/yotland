# Install

Three ways, from least to most commitment. All are x86_64 only.

## 1. Try it in a window

On any Linux with Nix and flakes:

```sh
nix run github:nazzacode/yotland#vm
```

User `yotland`, password `yotland`. It logs in by itself. The virtual machine draws on the CPU, so there is no blur and no animation, and the wallpaper is one still frame. You see the layout, the bar, the keys and the menu. You do not see the glass.

To see a slow version of it anyway, build the VM from a clone with `yotland.host.profile = "light"` in `tests/guest.nix`.

The first run downloads about 3 GB and compiles four small programs. See [limits](#known-limits).

`Super` often belongs to the desktop you run the window on. In QEMU, `Ctrl+Alt+G` gives the keyboard to the guest and takes it back.

## 2. Add it to NixOS

Needs NixOS 26.11 with flakes.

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

A complete example is in [`docs/examples/minimal`](examples/minimal/configuration.nix). If you already use Home Manager, import `nixosModules.withoutHomeManager` next to your own Home Manager module instead of `default`.

If you already run GDM, SDDM, LightDM or ly, it stays. If not, you get a text login screen.

NVIDIA is not configured for you. Follow the [NixOS wiki](https://wiki.nixos.org/wiki/NVIDIA).

How much the graphics card is asked to do is `yotland.host.profile`:

| Profile | Blur | Shadows, animation | For |
|---|---|---|---|
| `full` | three passes | both | a discrete GPU |
| `light` | two passes, three in light mode | animation only | integrated graphics |
| `software` | none | neither | virtual machines |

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

Then log out and in once. Until you do, the old bar and menu keep running beside the new ones. Your own files stay: `user.lua`, `tree.lua`, the bar if you changed it, wallpaper and glass.

Something wrong: `sudo nixos-rebuild switch --rollback`, or pick the previous entry in the boot menu.

## Remove

Set `yotland.enable = false` and rebuild. Delete `~/.config/DankMaterialShell` and `~/.config/ghostty/themes/yotland-*` if you want nothing left.

## Known limits

- Tested in virtual machines only, on the CPU. The desktop it comes from runs on two machines. Report what happens on yours.
- Four small programs are compiled on your machine, because there is no binary cache yet: the patched shell, two glass plugins and the shader player. Hyprland itself comes ready-made. Only `yotland.hyprland.resizePatch = true` compiles it, which takes 15 minutes to an hour. You need it to grab a tiled border itself with the mouse; `Super` + right-drag works without.
- Hyprland stays at 0.56.2, although NixOS 26.11 ships 0.57: the glass tabs do not build on 0.57 yet. The shell and the graphics driver (Mesa) come from the same older revision, so their fixes arrive when that revision is moved. The flake pins them together; do not override one alone.
- With the NVIDIA driver this mix of two revisions is untested.
- x86_64 only, one user per machine.
- Light glass over a very dark wallpaper leaves small text, such as the workspace numbers, with less contrast than it should have. Make the glass more tinted, or use dark mode.
- Websites are glass only in the Zen browser, [when you turn that on](change.md#zen). Editors are faded as a whole, not glass.
- The shell's settings are copied once and then belong to you, so a new default bar layout in a later version does not reach you by itself.
