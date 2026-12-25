# Leader

Option: `yotland.leader.enable`. File: `leader/tree.lua`. Engine: [Arpeggio](https://github.com/nazzacode/arpeggio).

Tap `Super` and type. `o b` opens the browser, `c r` captures a region, `d g l` makes the glass more tinted. After a quarter of a second the choices appear. If something has a direct key, the menu shows it next to the entry. `/` searches the whole menu. The default tree is [listed here](generated/leader.md).

## Your own menu

```sh
cp /etc/yotland/root/leader/tree.lua ~/.config/yotland/tree.lua
chmod u+w ~/.config/yotland/tree.lua
```

Edit, save, reload (tap `Super`, `,`, `r`). An entry is a key, a description and an action:

```lua
{ "n", "notes", {                                -- a submenu
  { "n", "new note", "obsidian" },               -- a shell command
  { "f", "float it", hl.dsp.window.float() },    -- a Hyprland dispatcher
  { "l", "louder", "…", chord = "M-l" },         -- shows the direct key
} },
```

If the file has an error, a notification says so and the direct keys keep working. After you fix it, run `yot-config retry` in a terminal.

## Tapping Super

A tap is turned into a key by [keyd](https://github.com/rvaiya/keyd), which reads every keyboard on the machine as root. If you do not want that, set `yotland.leader.tapSuper = false` and use `Super+Space`.
