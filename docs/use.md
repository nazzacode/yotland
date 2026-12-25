# The first ten minutes

Tap `Super` for the menu. `Super+/` shows every key; type to filter it.

![The key sheet: a table of go, move and rearrange, then the single keys by group](img/keys.webp)

## Keys

| Key | Does |
|---|---|
| `Super+Enter` | terminal |
| `Super+D` | launcher |
| `Super+H` `Super+L` | previous, next tab, then the window beside it |
| `Super+J` `Super+K` | window below, above |
| `Super+Shift+H` `Super+Shift+L` | move the window that way |
| `Super+0` … `Super+9`, `Super+A` `Super+B` | go to a workspace; with `Shift`, send the window there |
| `Super+Q` | close |
| `Super+F` | fullscreen |
| `Super+Escape` | lock; with `Shift`, the power menu |
| `Super+Shift+S` | screenshot of a region |

The modifier says what kind of thing happens:

| Modifier | Role | Windows | Workspaces | Monitors |
|---|---|---|---|---|
| `Super` | go | `hjkl` focus | `0`–`b` | `,` `.` |
| `Super+Shift` | move, send | `hjkl` move | `0`–`b` send | `,` `.` send |
| `Super+Ctrl` | rearrange | `hjkl` swap | | `,` `.` move workspace |
| `Super+Alt` | system | glass level | | bar to next screen |

[All of them](generated/keys.md).

## Tabs and columns

The first window on a workspace starts a group of tabs. The next one opens as a tab in it, so nothing on screen moves.

- `Super+Shift+L` moves a tab along. Past the last one it joins the tabs of the next column, or becomes a column itself if there is none.
- `Super+Shift+J` splits it off below, `Super+Shift+K` above
- `Super+T` tabs or untabs the whole workspace
- `Super+R` steps the width through ⅓, ½, ⅔; `Super+Shift+R` the height
- `Super+arrows` move a border. So does `Super` + right-drag.
- `Super+Backspace` makes everything even again

Everything always fits the screen; nothing scrolls. Each workspace remembers its columns. More in [Colonnade's README](https://github.com/nazzacode/colonnade).

`Super+'` shows a floating layer over any workspace, called scratch here and drawers in Colonnade. `Super+Shift+'` puts a window in or takes it out. `Super+Shift+Enter` is a drop-down terminal.

## The menu

Tap `Super` and type. `o b` opens the browser, `c r` captures a region, `d g l` makes the glass more tinted. After a quarter of a second the choices appear. If something has a direct key, the menu shows it next to the entry. `/` searches the whole menu.

![The menu after a tap on Super](img/menu.webp)

## Glass

`Super+Alt+-` clearer, `Super+Alt+=` more tinted, `Super+Alt+0` back. One level for the bar, its popups, the tabs and the terminal. There is a slider in the control centre too. `Super+Shift+T` switches between dark and light.

## Bar and wallpaper

- `Super+P` hides the bar. `Super+Shift+P` switches between pills (above) and plain text (below):

  ![The same bar twice, as pills and as plain text](img/bar.webp)
- `Super+Alt+M` moves the full bar to the next screen; the others keep the workspaces
- `Super+N` shows a dock, for the mouse
- `Super+O` overview, `Super+Shift+V` clipboard
- `Super+W` picks a wallpaper
