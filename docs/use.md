# The first ten minutes

Tap `Super` for the menu. `Super+/` shows every key; type to filter it.

![The first page of the key sheet](img/keys.webp)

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
| `Super+Alt` | a little more or less | `jk` volume, `hl` brightness, `↑↓` glass | | |

[All of them](generated/keys.md).

## Tabs and columns

The first window on a workspace starts a group of tabs. The next one opens as a tab in it, so nothing on screen moves.

- `Super+Shift+L` moves a tab along. Past the last one it joins the tabs of the next column, or becomes a column itself if there is none.
- `Super+Shift+J` splits it off below, `Super+Shift+K` above
- `Super+T` tabs or untabs the whole workspace
- `Super+R` steps the width through ⅓, ½, ⅔; `Super+Shift+R` the height
- `Super+arrows` move a border. So does `Super` + right-drag.
- `Super+Backspace` makes everything even again
- `Super+Z` puts the windows back to where they stood, `Super+Shift+Z` forward again
- `Super+Alt+V` lets all windows stand freely with air round them; again, and they are back in their columns
- ``Super+` `` clears the desk: a tap and it stays clear, hold it and it comes back when you let go

Everything always fits the screen; nothing scrolls. Each workspace remembers its columns. The layout is `desktop/tabstack`, also [on its own](https://github.com/nazzacode/tabstack) for other Hyprland setups.

`Super+'` shows a floating layer over any workspace, called scratch here and drawers in Tabstack. `Super+Shift+'` puts a window in or takes it out. `Super+Shift+Enter` is a drop-down terminal.

## The menu

Tap `Super` and type. `o b` opens the browser, `c r` captures a region, `, s` opens the settings. If something has a direct key, the menu shows it next to the entry. `/` searches the whole menu, also what it does not show: brightness, media, layout, the scratch layer.

![The menu after a tap on Super](img/menu.webp)

## Glass

One slider, one line: solid light at the left end, clear in the middle, solid dark at the right end. It is in the control centre, and `Super+Alt+G` brings it up. `Super+Alt+↑` more, `Super+Alt+↓` less, `Super+Alt+0` back. It sets the bar, its popups, the tabs, the terminal and the files window. The terminal's colours come from the wallpaper; `/etc/yotland/root/bin/term-colours fixed` stops that. `Super+Shift+T` switches between dark and light.

The glass never gets so clear that text on it stops being readable. How that is worked out: [`design/SPEC.md`](../desktop/design/SPEC.md).

## Bar and wallpaper

![The bar moves from the top edge to the bottom edge and back](img/bar.webp)

- The bar is plain text on the wallpaper. It is dark or light by what is behind it, measured for each wallpaper. `Super+U` hides it.
- `Super+[` opens the calendar (`yot-calendar add` brings yours in, read only), `Super+]` the control centre
- Tap `Super`, `,`, `b` for its look: pills instead of plain text, at the bottom instead of the top, workspaces as words or drawn small
- Twelve workspaces, all of them always in the bar; the settings go from 1 to 16
- The dock shows on an empty workspace and leaves when a window opens. Push the bottom edge to see it, `Super+N` turns it over on this workspace. Drag an icon to move it; over the thin line it stays there, off the dock it goes
- Down or Tab in the empty `Super+D` shows every program there is
- `Super+D` also does things: "volume 20", "brightness 60", "glass 30", "light mode", "next song", "next wallpaper", "do not disturb", "name this workspace web". Each has an Undo
- Tap `Super`, `t`, `m` for a timer beside the clock
- Everything larger or smaller: the Size slider in the control centre
- All of this in one window with a search: `Super+P`, or the mark at the left end of the bar
- `Super+O` or three fingers up: every workspace. Go there, drag windows from one to another, `r` names one, `/` finds a window
- `Super` tapped twice: the windows of this workspace side by side, also those behind a tab
- `Super+Shift+V` clipboard
- `Super+W` picks a wallpaper: arrows to move, `Enter` to take it, `f` keeps it under Favourites, `p` freezes a moving one, `1` to `5` for the groups, `/` to search
- `Super+Esc` locks: the time, the date and the password. The letters take their colour from the picture behind them
