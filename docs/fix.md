# When it breaks

## A config error

A mistake in your own `user.lua` or `keys.lua` costs only that file: a notification names it, and everything else loads. A mistake in your `tree.lua` gives you the default menu until it is fixed.

If Yotland's own config fails to load, after an update for example, the last version that worked runs instead. `yot-config status` shows the error and recent crashes, `yot-config retry` loads the config again.

## A crash

Hyprland normally comes back in safe mode after a crash. Here it comes back in your own config, and a notification says where the report is. Open apps are lost. A third crash within two minutes starts a small rescue config with a terminal, a launcher and log out; a fifth starts safe mode.

In the rescue config, `Super+Shift+R` tries the full desktop again.

## The bar is gone

It restarts by itself within a few seconds. If it does not, open a terminal with `Super+Enter` and run `dms run -d`.

## The Super key does nothing

Click the mark at the left end of the bar, then Programs: every program opens from there with the mouse. The dock on an empty workspace works too.

Then tap `Caps Lock` once, unplug the keyboard and plug it in again, and run `hyprctl reload` in a terminal. If the key is still dead, log out from the same menu. Some keyboards have a game mode that turns the Super key off, often `Fn` with that key or with `F6`.

## A freeze

These keys are read outside Hyprland, so they work while it hangs:

| Key | Does |
|---|---|
| `Ctrl+Alt+Backspace` | saves the log, ends Hyprland, back to the login screen |
| `Ctrl+Alt+F3`, `Ctrl+Alt+F2` | text console, back |
| `Ctrl+Alt+Shift+Backspace` | syncs the disks and reboots at once |

`hypr-rescue` does the same as the first one from a console or over ssh.

If the keyboard is dead too, the kernel's own keys are on: `Alt+SysRq+K`, or `R E I S U B` one after the other with `Alt+SysRq` held.

## A bad update

Choose the previous entry in the boot menu, or run `sudo nixos-rebuild switch --rollback`.

## A part does nothing

`yotland.layout.enable = true` without `yotland.enable` has no session to run in, and the rebuild warns you. See [only some of it](change.md#only-some-of-it).

## No glass

In a virtual machine without a GPU there is none: that is the `software` profile. The glass plugins load once per session, so after turning `yotland.glass.enable` on or off, log out and in.
