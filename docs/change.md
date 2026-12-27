# Make it yours

Which parts run and how they start is set in Nix: [every option](generated/options.md). The files below are yours, and Yotland never writes to them.

## Only some of it

Keep `yotland.enable` on, since it starts the session, and turn off what you do not want. This is the layout and nothing else:

```nix
yotland = {
  enable = true;
  user = "you";
  bar.enable = false;
  glass.enable = false;
  leader.enable = false;
  wallpaper.enable = false;
  webapps.enable = false;
};
```

Without the bar there are no notifications, lock screen, clipboard history, screenshots, power menu or switch between dark and light, and their keys do nothing. `Super+D` opens a plain launcher (fuzzel) instead. Log out with tap `Super`, `q`, `E`, or with `Ctrl+Alt+Backspace` if the menu is off too.

## Keys

`~/.config/yotland/user.lua` runs last. Tap `Super`, `,`, `u` to edit it; it takes effect when you close the editor:

```lua
hl.bind("SUPER + F9", hl.dsp.exec_cmd("my-script"), { description = "my script" })
```

To change a built-in key, unbind it first: `hl.unbind("SUPER + G")`. Bindings made here work, but do not appear in the key sheet, and the sheet keeps listing a key you unbound.

## Menu

Tap `Super`, `,`, `m`: it makes your own copy, `~/.config/yotland/tree.lua`, and opens it. Saving it reloads the menu. An entry is a key, a description and an action:

```lua
{ "n", "notes", {                                -- a submenu
  { "n", "new note", "obsidian" },               -- a shell command
  { "f", "float it", hl.dsp.window.float() },    -- a Hyprland dispatcher
  { "l", "lock", "dms ipc call lock lock", chord = "M-ESC" }, -- shows the direct key
  { "p", "print", "lp ~/note.txt", hide = true }, -- not shown; its letter and the search find it
} },
```

If the file has an error, a notification names the line, you get the default menu until it is fixed, and the direct keys keep working.

A tap on `Super` is noticed by [keyd](https://github.com/rvaiya/keyd), which reads every keyboard on the machine as root. If you do not want that, set `yotland.leader.tapSuper = false` and use `Super+Space`.

## Web apps

A site in a window of its own, with a place in the launcher and the menu:

```nix
yotland.webapps.apps = {
  mail = { name = "Mail"; url = "https://mail.example.org/"; keywords = [ "inbox" ]; };
};
```

Setting `apps` replaces the three examples. The menu gives each one a letter under `o`.

They run in Chromium with `--app`. Another Chromium-family browser: `yotland.webapps.browser = "brave";`, and install it yourself. Firefox has no equivalent mode and does not work here.

## Wallpapers

Put pictures, videos and shaders in `~/Pictures/Wallpapers`, then `Super+W`. Six shaders are included; no videos or photographs are. A shader that is too slow for your graphics card is measured first and not started.

`~/.config/wallpick/config` holds the settings, for example `folders = ~/Pictures:/mnt/photos`. On a laptop with an NVIDIA card next to the integrated one, `prefix = nvidia-offload` draws videos and shaders on the NVIDIA card. The rest is in [Wallpick's README](https://github.com/nazzacode/wallpick); the picker here is Yotland's own, so its keys are the ones in [use.md](use.md).

## Bar

What is on the bar and everything else of the shell: tap `Super`, `,` twice. It writes `~/.config/DankMaterialShell/settings.json`. Yotland puts its version there once, on the first rebuild, and afterwards only updates the sizes and the glass tint in it. A bar you rearranged stays yours. To get the shipped layout back, delete the file and rebuild.

`/etc/yotland/root/bin/design` prints the sizes in use and sets them: `design size +`, `design corner 0`, `design font "Hanken Grotesk"`.

App icons are drawn again as one set: only the mark, quiet colours, all of the same visual size. `yot-logos off` gives you the apps' own back. A logo that came out badly: `yot-logos add NAME FILE`. More in [`logos/README.md`](../desktop/logos/README.md).

Tab logos are picked by the rules in `desktop/hypr/tab-icons.lua`.
