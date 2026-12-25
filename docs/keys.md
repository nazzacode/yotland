# Keys

Every binding is a row in one table in [`hypr/hyprland.lua`](../hypr/hyprland.lua): group, keys, description, action. [`hypr/keys.lua`](../hypr/keys.lua) turns the rows into bindings, into the key sheet on `Super+/`, and into [the full list](generated/keys.md).

| Modifier | Role | Windows | Workspaces | Monitors |
|---|---|---|---|---|
| `Super` | go | `hjkl` focus | `0`–`b` | `,` `.` |
| `Super+Shift` | move, send | `hjkl` move | `0`–`b` send | `,` `.` send |
| `Super+Ctrl` | rearrange | `hjkl` swap | | `,` `.` move workspace |
| `Super+Alt` | system | glass level | | bar to next screen |

Ten to start with:

| Key | Does |
|---|---|
| tap `Super` | leader menu |
| `Super+/` | key sheet |
| `Super+Enter` | terminal |
| `Super+D` | launcher |
| `Super+H` `Super+L` | previous, next tab, then the neighbouring window |
| `Super+Shift+H` `Super+Shift+L` | move the window that way |
| `Super+J` `Super+K` | down, up |
| `Super+Q` | close |
| `Super+0` … `Super+B` | workspace |
| `Super+Shift+Escape` | power menu |

## Your own

`~/.config/yotland/user.lua` runs last. Tap `Super`, `,`, `u` to edit it; it takes effect when you close the editor. If you edit it another way, reload: tap `Super`, `,`, `r`.

```lua
hl.bind("SUPER + F9", hl.dsp.exec_cmd("my-script"), { description = "my script" })
```

To change a built-in key, unbind it first: `hl.unbind("SUPER + G")`. Bindings made here work, but do not appear in the key sheet, and the sheet keeps listing a key you unbound. The Keyboard Shortcuts page in the shell's settings does not know Yotland's keys; leave its Setup button alone.
