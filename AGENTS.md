# For your AI

Yotland is a NixOS desktop on Hyprland. All of it is text: Nix for what is installed, Lua for keys and windows, QML for the menu. Someone who runs it will ask you to change it. This page says where, and how to know it worked.

## Where a change goes

| They want | Edit | Takes effect |
|---|---|---|
| another key, a window rule | `~/.config/yotland/user.lua` | on save |
| another menu entry | `~/.config/yotland/tree.lua`, see [docs/change.md](docs/change.md) | on save |
| a part on or off, web apps | the `yotland` options in their NixOS config, [all of them](docs/generated/options.md) | after `nixos-rebuild switch` |
| another program | `environment.systemPackages` in their NixOS config | after a rebuild |
| something Yotland can't do yet | this repository, [CONTRIBUTING](.github/CONTRIBUTING.md) | with `yotland.liveDir`, on save |

Never edit `/etc/yotland` or `/nix/store`: both are made new by every rebuild.

## Before you add a key

Read [docs/generated/keys.md](docs/generated/keys.md). `Super` goes somewhere, `Super+Shift` moves something. Everything rarer belongs in the menu behind a tap on `Super`.

## Check it

- `yot-config status` says whether the config loaded, and shows the last error.
- `hyprctl configerrors` should print nothing.
- `nixos-rebuild build` before `switch`. If a switch was bad: `nixos-rebuild switch --rollback`, or the version before at boot.
- Don't start a second Hyprland or test graphics settings in the session they are working in. A crash there closes every program. Use the [virtual machine](README.md#try-it).

## Help and repair

With `yotland.help.enable` (every install from the USB stick) there is `yotland-help`. `yotland-help report` writes `~/yotland-report.txt`: read it first. `~/yotland` is the user's own copy of this repository: change it there, on a branch, then `yotland-help try` builds the computer from it. Commit what works. To send it back: `gh pr create`, or a friend who was let in fetches the branch over `ssh`. No machine names, addresses or accounts in a commit; `tests/scrub-check.sh` checks.

## In this repository

`modules/` holds the options, `pkgs/` the patched programs, `desktop/` everything that runs. Sizes, colours and the font come from `desktop/design/tokens.json`; [desktop/design/SPEC.md](desktop/design/SPEC.md) says what each is for. Tests: `nix build -L .#checks.x86_64-linux.lua`. After changing keys, menu or options: `nix run .#docs-update`.
