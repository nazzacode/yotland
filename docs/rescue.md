# When it breaks

Option: `yotland.rescue.enable`. Files: `hypr/init.lua`, `scripts/hypr-rescue.sh`, `scripts/hypr-shim.sh`.

## A config error

`hypr/init.lua` loads the config. If that fails, the last version that worked runs instead, and a notification names the error. Fix the file and it loads by itself. An error in your own `user.lua` leaves out what comes after the bad line, or the whole file if it cannot be read as Lua; fix it and reload.

## A crash

Hyprland normally comes back in safe mode after a crash. Here it comes back in your own config, and a notification says where the report is. Open apps are lost. A third crash within two minutes starts a small rescue config with a terminal, a launcher and log out; a fifth starts safe mode.

From the rescue config, `Super+M` logs out; logging in again gives you the full desktop.

## The bar is gone

The bar restarts by itself after a crash. If it stays away, open a terminal with `Super+Enter` and run `dms run -d`.

## A freeze

These keys are read outside Hyprland, so they work while it hangs:

| Key | Does |
|---|---|
| `Ctrl+Alt+Backspace` | saves the log, ends Hyprland, back to the login screen |
| `Ctrl+Alt+F3`, `Ctrl+Alt+F2` | text console, back |
| `Ctrl+Alt+Shift+Backspace` | syncs the disks and reboots at once |

`hypr-rescue` does the same as the first one from a console or over ssh.

If the keyboard is dead too, the kernel's own keys are on: `Alt+SysRq+K`, or `R E I S U B` one after the other.

## A bad update

Choose the previous entry in the boot menu.
