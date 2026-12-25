# Make it yours

Which parts run and how they start is set in Nix: [every option](generated/options.md). The files below are yours, and Yotland never writes to them.

## Keys

`~/.config/yotland/user.lua` runs last, on every reload:

```lua
hl.bind("SUPER + F9", hl.dsp.exec_cmd("my-script"), { description = "my script" })
```

To change a built-in key, unbind it first: `hl.unbind("SUPER + G")`. Bindings made here work, but do not appear in the key sheet. To reload, tap `Super`, `,`, `r`.

## Menu

```sh
mkdir -p ~/.config/yotland
cp /etc/yotland/root/leader/tree.lua ~/.config/yotland/tree.lua
chmod u+w ~/.config/yotland/tree.lua
```

Edit, save, reload. An entry is a key, a description and an action:

```lua
{ "n", "notes", {                                -- a submenu
  { "n", "new note", "obsidian" },               -- a shell command
  { "f", "float it", hl.dsp.window.float() },    -- a Hyprland dispatcher
  { "l", "lock", "dms ipc call lock lock", chord = "M-ESC" }, -- shows the direct key
} },
```

If the file has an error, a notification says so and the direct keys keep working.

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

Put pictures, videos and shaders in `~/Pictures/Wallpapers`, then `Super+W`. Three shaders are included; no videos or photographs are. A shader that is too slow for your graphics card is measured first and not started.

`~/.config/wallpick/config` holds the settings, for example `folders = ~/Pictures:/mnt/photos`. On a laptop with an NVIDIA card next to the integrated one, `prefix = nvidia-offload` draws videos and shaders on the NVIDIA card. The rest is in [Wallpick's README](https://github.com/nazzacode/wallpick).

## Bar

Change anything in the shell's own settings window: tap `Super`, `,`, `s`. It writes `~/.config/DankMaterialShell/settings.json`. Yotland puts its version there once, on the first rebuild, and afterwards only updates the sizes and the glass tint in it. The weather starts out set to New York; change it under Time & Weather. To get the shipped layout back, delete the file and rebuild.

App icons are redrawn at one size with one corner. `yot-icons glass` is the default, one quiet colour; `yot-icons colour` keeps their own, `tint` uses the theme's, `off` leaves them alone. After installing a Flatpak, run `yot-icons`.

Tab logos are picked by the rules in `hypr/tab-icons.lua`.
