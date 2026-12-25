# Layout, tabs and tab logos

Option: `yotland.layout.enable`. Files: `hypr/colonnade.lua`, `hypr/scratch.lua`, `hypr/tab-icons.lua`.

To use the layout and nothing else, keep `yotland.enable` on, since it starts the session, and turn the rest off:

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

`yotland.layout.enable = true` without `yotland.enable` does nothing, and the rebuild warns you.

## Tabs

The first window on a workspace starts a tab group. The next one opens as a tab in it. Nothing on screen moves.

- `Super+H` / `L` walks the tabs, then the windows beside them
- `Super+Shift+H` / `L` moves a tab along; past the edge it leaves the group
- `Super+T` tabs or untabs the whole workspace

## Colonnade

The default tiling. Columns, each with one or more rows. Widths and heights are weights, so everything always fits the screen and nothing scrolls. State is kept per workspace and survives a reload.

- a window that leaves its tabs gets a column of its own
- `Super+Shift+J` / `K` splits it below or above
- `Super+R` cycles the width through ⅓, ½, ⅔; `Super+Shift+R` the height
- `Super+arrows` moves a border; so does the mouse, with `yotland.hyprland.resizePatch`
- `Super+Ctrl+M` mirrors the columns, `Super+Ctrl+T` turns columns into rows

`Super+\` cycles to the other layouts: dwindle, master, centred, scrolling.

It is one file without dependencies. From another Hyprland 0.56 Lua config: `require("colonnade")(state_dir, function() end)`.

## Scratch

A floating layer over any workspace, with five slots: centre, left, right, top, bottom. They tile together. `Super+'` shows and hides it, `Super+Shift+'` puts a window in or takes it out. `Super+Shift+Enter` is a drop-down terminal on a layer of its own.

## Tab logos

Each tab carries its app's logo, one colour. Rules are in `hypr/tab-icons.lua`: a window class or title, and an icon name from Simple Icons or `hypr/tab-icons/`. Web apps are matched by their name in `yotland.webapps.apps`.
