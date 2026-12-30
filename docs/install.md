# Install

Three ways. All need an ordinary PC (x86_64: Intel or AMD), not a Mac with an Apple chip and not a Raspberry Pi.

| You have | Take | It changes |
|---|---|---|
| any Linux with Nix, and want a look | [a window](#1-try-it-in-a-window) | nothing |
| NixOS 26.11 | [a few lines](#2-add-it-to-nixos) | your NixOS, and you can go back |
| a computer or a disk to give it | [the USB stick](#3-from-a-usb-stick) | nothing until you install; then one whole disk |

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

Needs NixOS 26.11; `nixos-version` tells you. Your `/etc/nixos/configuration.nix` stays the file it is. Two steps:

**One new file.** `sudo nano /etc/nixos/flake.nix`, and paste this as it is:

```nix
{
  inputs.yotland.url = "github:nazzacode/yotland";

  outputs = { yotland, ... }: {
    nixosConfigurations.nixos = yotland.inputs.nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [ yotland.nixosModules.default ./configuration.nix ];
    };
  };
}
```

**A few lines in the old one.** `sudo nano /etc/nixos/configuration.nix`, and add before the last `}`:

```nix
  yotland = {
    enable = true;
    user = "you";                 # your user name; it must exist in users.users
    host = {
      keyboard = "us";            # gb, de, fr …
      profile = "light";          # built-in graphics; "full" for a strong graphics card
    };
  };
```

Then build it, and restart the computer. It downloads about 3 GB, takes about ten minutes, and needs 10 GB of disk:

```sh
sudo nixos-rebuild boot --flake /etc/nixos#nixos
```

Choose Yotland at the login screen: with GDM (GNOME), pick your name, then the wheel at the bottom right. (Not "Hyprland (uwsm-managed)": it needs a program that is not there and brings you back to the login.) Tap `Super` for the menu, press `Super+/` for the keys. Your old desktop is still in the same list, and the system from before is still in the start menu.

`nixos` is the name a computer gets from the NixOS installer. If yours has another one, put that in both places; then a plain `sudo nixos-rebuild switch` finds it from now on.

If `/etc/nixos` is a Git repository, `git add flake.nix` first: Nix does not see files Git does not know. If you already have a flake, add the input and the module to it.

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

## 3. From a USB stick

The stick starts the whole desktop on your own graphics card, so this is also the way to see the glass without installing. Nothing on the computer changes until you install.

You need a stick of 8 GB or more; it is erased. To install, you also need a disk of at least 32 GB that Yotland can have for itself, and 4 GB of memory.

**Make the stick.** There is no ready-made file to download yet. On a computer with Nix:

```sh
nix build github:nazzacode/yotland#iso    # result/iso/yotland-x86_64-linux.iso
```

Write it with [Impression](https://apps.gnome.org/Impression/), [balenaEtcher](https://etcher.balena.io) or, on Windows, [Rufus](https://rufus.ie) in DD mode.

**Start from it.** Turn Secure Boot off in the computer's setup screen (usually `F2` or `Del` right after switching on), then choose the stick in the boot menu (`F12`, `F11` or `Esc`). If the computer has Windows with BitLocker, save its recovery key first: Windows may ask for it after this. The first start takes a minute or two, part of it with an empty screen.

**Install.** Click the message "Running from the stick", or press `Super+Enter` and type `sudo yotland-install`. It asks for

1. Wi-Fi, if there is no cable. The system itself is on the stick
2. the disk, from a list with sizes, models and what is on each
3. keyboard, time zone, your name, a password

and changes nothing before the last question, where you type the name of the disk. A disk that is not empty needs its name typed twice. It takes one whole disk; it cannot share a disk with Windows. Installing Yotland on a second disk leaves the first one as it is: choose which one starts in the boot menu.

To divide the disk yourself, for encryption or a second system, mount your partitions at `/mnt` first, as in the [NixOS manual](https://nixos.org/manual/nixos/stable/#sec-installation-manual-partitioning). The installer then uses them as they are.

Your computer is described in `/etc/nixos/configuration.nix`. Change it and run `sudo nixos-rebuild switch`.

**No internet, or something is broken.** Open "Help and repair" from the launcher (`Super+D`), or type `yotland-help`; it is on the stick and on the installed system. It looks for Wi-Fi, and says how to use a phone on a USB cable instead. Once you are online it starts Claude in your own copy of Yotland (you sign in with your own account), updates, and can let a friend work on this computer until you stop it. In your own NixOS config the switch is `yotland.help.enable`.

## Update

Installed from the stick: a message on the right says when there is a newer version, and stays until you click it. The click opens a window: type your password, and log out or restart when it says so. The same is in the menu behind the mark in the bar, and `yotland-help update` does it from a terminal. In your own NixOS config the switch is `yotland.updates.enable`. By hand:

```sh
sudo nix flake update yotland --flake /etc/nixos && sudo nixos-rebuild switch
```

Then log out and in once. Until you do, the old bar and menu keep running beside the new ones. Your own files stay: `user.lua`, `tree.lua`, the bar if you changed it, wallpaper and glass.

Something wrong: `sudo nixos-rebuild switch --rollback`, or pick the previous entry in the boot menu.

## Remove

Set `yotland.enable = false` and rebuild. Delete `~/.config/DankMaterialShell` and `~/.config/ghostty/themes/yotland-*` if you want nothing left.

## Known limits

- Tested in virtual machines only, on the CPU. The desktop it comes from runs on two machines. Report what happens on yours.
- Installed from the stick, nothing is compiled. The other two ways, and later updates, compile four small programs on your machine, because there is no binary cache yet: the patched shell, two glass plugins and the shader player. Hyprland itself comes ready-made. Only `yotland.hyprland.resizePatch = true` compiles it, which takes 15 minutes to an hour. You need it to grab a tiled border itself with the mouse; `Super` + right-drag works without.
- Hyprland stays at 0.56.2, although NixOS 26.11 ships 0.57: the glass tabs do not build on 0.57 yet. The shell and the graphics driver (Mesa) come from the same older revision, so their fixes arrive when that revision is moved. The flake pins them together; do not override one alone.
- NVIDIA is untested. The installer leaves you on the free driver and writes the lines for NVIDIA's own into `configuration.nix`, switched off. Those files need glibc 2.38 or older, and Hyprland here has 2.42, so mixing the two revisions should not be the problem.
- The installer does not encrypt the disk, and offers a keyboard layout but not its variants (Dvorak, Swiss French); for those, set `kb_variant` in [`user.lua`](change.md#keys).
- x86_64 only, one user per machine.
- Light glass over a very dark wallpaper leaves small text, such as the workspace numbers, with less contrast than it should have. Make the glass more tinted, or use dark mode.
- Websites are glass only in the Zen browser, [when you turn that on](change.md#zen). Editors are faded as a whole, not glass.
- The shell's settings are copied once and then belong to you, so a new default bar layout in a later version does not reach you by itself.
