# Bar and shell

Option: `yotland.bar.enable`. Files: `dms/`, `pkgs/dms-shell.nix`, `bin/dms-design`, `design/tokens.json`.

The bar, launcher, notifications, control centre, overview, lock screen and power menu are [DankMaterialShell](https://github.com/AvengeMedia/DankMaterialShell) 1.6.2 with six patches: grouped pills, a combined stats pill, the glass tint, a glass volume display, and workspace marks that are right on every screen.

- `Super+P` hides the bar, `Super+N` the dock
- `Super+Alt+M` moves the full bar to the next screen; the others keep the workspaces
- `Super+D` launcher, `Super+O` overview, `Super+Shift+V` clipboard, `Super+Escape` lock
- `Super+Shift+T` dark or light; the terminal and GTK apps follow

Sizes come from `design/tokens.json`, shared with the tab strip.

## Settings

Change anything in the shell's own settings window (tap `Super`, `,`, `s`). It writes `~/.config/DankMaterialShell/settings.json`. Yotland puts its version there once, on the first rebuild, and afterwards only updates the sizes and the glass tint in it. The weather starts out set to New York; change it under Time & Weather. To get the shipped layout back, delete the file and rebuild.
