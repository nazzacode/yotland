# Contributing

Issues and small pull requests are welcome. One person maintains this next to other work, so answers can take a week or two, and an idea may be declined because it does not fit how the desktop is used here.

A bug report needs: `hyprctl version`, your GPU, the `yotland` part of your configuration, and `~/.local/state/hypr-crash` or `journalctl --user -b` if something crashed. Read them for anything private first.

## Setup

```sh
nix develop                                # Lua, Python, and the pre-commit hook
nix build -L .#checks.x86_64-linux.lua     # config syntax and loader test
nix build -L .#checks.x86_64-linux.desktop # boots it in a virtual machine
nix run .#docs-update                      # after changing keys, the menu or options
```

To see changes as you save them, run the desktop from your clone: set `yotland.liveDir = "/home/you/src/yotland/desktop";` and rebuild once. From then on, saving a Lua file reloads the desktop, and a file that fails to load leaves the last good one running. Changes to `modules/` and `pkgs/` still need a rebuild.

## How it fits together

```
flake.nix
├─ modules/        NixOS options → services, packages, files. One file per part
├─ pkgs/           plugins, patched shell
└─ desktop/        what runs: Lua, shell, theme, wallpapers. One store path
                      │
                      ▼
/etc/yotland/
├─ root            → that store path, or yotland.liveDir
├─ settings.lua    your options, for Lua to read
├─ tabstack       → layout, scratch layer, mouse resize (flake input)
├─ hypr-plugins/   → glass plugins
└─ webapps.lua
                      │
                      ▼
~/.config/hypr/hyprland.lua → root/hypr/init.lua → root/hypr/hyprland.lua
                      │ starts
        ┌─────────────┼──────────────┬──────────────┐
       bar           menu       wallpaper      name watcher
```

- Nix installs things and writes settings. Behaviour is in Lua and shell, which can be edited without a rebuild.
- `/etc/yotland/root` is the one path every script and Lua file starts from. `YOTLAND_DIR` overrides it, which is how the tests run.
- `init.lua` runs the config, and keeps a copy of the last one that loaded.
- One table in `hypr/hyprland.lua` makes the bindings, the key sheet and the docs.
- `desktop/arpeggio` draws the menu, the key sheet, the overview and the settings window. A new setting is a command and one line in `arpeggio/shell/settings.json`.
- `desktop/design/tokens.json` holds the sizes; the shell's theme holds the colours. Everything else reads them. How the glass tint is worked out is in `desktop/design/SPEC.md`.
- State is in `~/.local/state/yotland`: gaps, columns, workspace names, the last good config.

## Rules of the code

- small files, functions over state
- a new key picks its modifier by role ([use](../docs/use.md#keys)), and is a row in the table
- no paths outside `/etc/yotland`, `$XDG_*` and `YOTLAND_DIR`
- no machine names, addresses or accounts; `tests/scrub-check.sh` checks
- a patch to someone else's program says why in its header, and is offered upstream
