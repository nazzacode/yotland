# How it fits together

```
flake.nix
├─ modules/        NixOS options → services, packages, files. One file per part
├─ pkgs/           patched Hyprland, plugins and shell
└─ root.nix        the runtime files, as one store path
                      │
                      ▼
/etc/yotland/
├─ root            → that store path, or yotland.liveDir
├─ settings.lua    your options, for Lua to read
├─ arpeggio        → leader engine
├─ hypr-plugins/   → glass plugins
└─ webapps.lua
                      │
                      ▼
~/.config/hypr/hyprland.lua → root/hypr/init.lua → root/hypr/hyprland.lua
                      │ starts
        ┌─────────────┼──────────────┬──────────────┐
       bar          leader        wallpaper     name watcher
```

- Nix installs things and writes settings. Behaviour is in Lua and shell, which can be edited without a rebuild.
- `/etc/yotland/root` is the one path every script and Lua file starts from. `YOTLAND_DIR` overrides it, which is how the tests run.
- `init.lua` runs the config, and keeps a copy of the last one that loaded.
- One bind table makes the bindings, the key sheet and the docs.
- `design/tokens.json` holds the sizes; the shell's theme holds the colours. Everything else reads them.
- State is in `~/.local/state/yotland`: gaps, columns, workspace names, the last good config.

## Working on it

Clone, set `yotland.liveDir` to the clone, rebuild once. From then on, saving a Lua file reloads the desktop.
Nix files, patches and the tab font size still need a rebuild.
