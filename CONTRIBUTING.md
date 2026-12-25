# Contributing

Issues and small pull requests are welcome. One person maintains this next to other work, so answers can take a week or two, and an idea may be declined because it does not fit how the desktop is used here.

A bug report needs: `hyprctl version`, your GPU, the `yotland` part of your configuration, and `~/.local/state/hypr-crash` or `journalctl --user -b` if something crashed. Read them for anything private first.

## Setup

```sh
nix develop                                # Lua, Python, and the pre-commit hook
nix build -L .#checks.x86_64-linux.lua     # layout, scratch and loader tests
nix build -L .#checks.x86_64-linux.desktop # boots it in a virtual machine
nix run .#docs-update                      # after changing keys, the leader tree or options
```

To see changes as you save them, run the desktop from your clone: set `yotland.liveDir = "/home/you/src/yotland";` and rebuild once. From then on, saving a Lua file reloads the desktop, and a file that fails to load leaves the last good one running. Changes to `modules/` and `pkgs/` still need a rebuild.

## Rules of the code

- small files, functions over state
- a new key picks its modifier by role ([keys](docs/keys.md)), and is a row in the table
- no paths outside `/etc/yotland`, `$XDG_*` and `YOTLAND_DIR`
- no machine names, addresses or accounts; `release/scrub-check.sh` checks
- a patch to someone else's program says why in its header, and is offered upstream
