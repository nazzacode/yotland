# Bar and shell

Option: `yotland.bar.enable`. Files: `dms/`, `pkgs/dms-shell.nix`, `bin/dms-design`, `design/tokens.json`.

The bar, launcher, notifications, control centre, overview, lock screen and power menu are [DankMaterialShell](https://github.com/AvengeMedia/DankMaterialShell) 1.6.2 with nine patches: grouped pills or plain text, a combined stats pill, the glass tint in the bar and the popups, a glass volume display, app icons of one size, and workspace marks that are right on every screen.

With `yotland.bar.enable = false` all of these are gone, and their keys do nothing: `Super+D`, `Super+O`, `Super+Escape`, `Super+Shift+Escape`, `Super+Shift+V`, screenshots, and dark or light. Bind your own in [`user.lua`](keys.md#your-own). Log out with tap `Super`, `q`, `E`.

- `Super+P` hides the bar, `Super+N` the dock
- `Super+Shift+P` pills, or plain text with thin separators
- `Super+Alt+M` moves the full bar to the next screen; the others keep the workspaces
- `Super+D` launcher, `Super+O` overview, `Super+Shift+V` clipboard, `Super+Escape` lock
- `Super+Shift+T` dark or light; the terminal and GTK apps follow

Sizes come from `design/tokens.json`, shared with the tab strip.

## Icons

App icons come in many sizes and shapes. `yot-icons` redraws them for the dock and the launcher at one size, with one corner. `yot-icons glass` is the default, one quiet colour; `colour` keeps their own, `tint` uses the theme's, `off` leaves them alone. It runs on every rebuild. After installing a Flatpak, run `yot-icons`.

## Settings

Change anything in the shell's own settings window (tap `Super`, `,`, `s`). It writes `~/.config/DankMaterialShell/settings.json`. Yotland puts its version there once, on the first rebuild, and afterwards only updates the sizes and the glass tint in it. The weather starts out set to New York; change it under Time & Weather. To get the shipped layout back, delete the file and rebuild.
