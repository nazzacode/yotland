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

## Programs

What comes with the desktop is one list, [`modules/programs.nix`](../modules/programs.nix): Firefox, Ghostty, Files, a text editor, a picture viewer, a PDF viewer, mpv, a calculator. Your own list instead:

```nix
yotland.programs = with pkgs; [ firefox ghostty nautilus libreoffice ];
```

To add to it, use `environment.systemPackages`. What stays in the dock is `~/.config/yotland/dock.txt`, one name per line, or drag the icons.

## Keys

Tap `Super`, `,`, `k` to edit `~/.config/yotland/keys.lua`; it takes effect when you close the editor:

```lua
return function(K, ctx)
  local one, exec = K.one, ctx.exec
  return {
    one("Apps", "M-F9", "my script", exec("my-script")),
  }
end
```

`M` is Super, `S` Shift, `C` Ctrl, `A` Alt. Your keys show in the key sheet, and a key you name here no longer does what it did before.

Window rules, monitors and other Hyprland settings go in `~/.config/yotland/user.lua` (`Super`, `,`, `u`), which runs last.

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

Quicker, without a rebuild: copy the page's address and tap `Super`, `o`, `W`, or type `webapp add example.org`. Name and icon come from the page. `webapp list` shows them all, `webapp remove <name>` takes one away.

They run in Chromium with `--app`. Another Chromium-family browser: `yotland.webapps.browser = "brave";`, and install it yourself. Firefox does not work here. Zen does, see below.

## Zen

Websites can be glass too, in the [Zen browser](https://zen-browser.app). Zen is not in NixOS; it comes as a Flatpak:

```nix
yotland.zen.enable = true;
```

```bash
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install --user flathub app.zen_browser.zen
```

Open Zen once, close it, and open it again. It has the glass of the desktop then, follows the same slider, runs the web apps with your logins, and fetches [Glass Mode](https://github.com/nazzacode/glass-mode), the extension that makes 35 sites glass. New keys: `Ctrl+U` hides the top bar, `Ctrl+[` the tabs, `Ctrl+Shift+\` puts the tabs in a row, `Ctrl+Space` finds an open tab, `y` twice copies the address.

This changes the Zen profile you have. Your own `userChrome.css`, `userContent.css` and `user.js` stay and come after Yotland's. To take it all out again, turn the option off, rebuild, and run `bash /etc/yotland/root/bin/zen-skin off`.

## Tasks, answers, dictation

All three are off until you set them. The first two ask a service, with your own key; Yotland brings none.

```nix
yotland.todo.enable = true;            # your next tasks from Linear, on the wallpaper of an empty workspace
yotland.ask.model = "<model>";         # a question in Super+D gets an answer, from this model of the Anthropic API
yotland.dictation.enable = true;       # Super+S, speak, Super+S: the words are typed where the cursor is
```

- **Tasks**: make a key in Linear under Settings, Security & access, and put it into `~/.config/yotland/linear.key`. Yotland only reads. A click opens the task. Which tasks show: `Super`, `,` twice.
- **Answers**: put your Anthropic key into `~/.config/yotland/ask.key`. Once you type three words or more and pause, what you typed is sent to Anthropic, and you pay for it there. After Enter it may also do what `Super+D` can do by itself (sound, brightness, glass, light and dark, wallpaper, workspaces, open a program), each with an Undo, and write a message for you to send. It has no shell and sees no files.
- **Dictation** runs on this computer. Fetch the speech model once: `voxtype setup --download --model base.en`. For other languages set `yotland.dictation.model = "small"` and fetch that one. `/etc/yotland/root/bin/dictate cancel` throws a recording away. Settings of your own go into `~/.config/voxtype/config.toml`.

Keep other people out of the key files: `chmod 600 ~/.config/yotland/*.key`.

## Wallpapers

Put pictures, videos and shaders in `~/Pictures/Wallpapers`, then `Super+W`. Six shaders are included; no videos or photographs are. A shader that is too slow for your graphics card is measured first and not started.

`~/.config/wallpick/config` holds the settings, for example `folders = ~/Pictures:/mnt/photos`. On a laptop with an NVIDIA card next to the integrated one, `prefix = nvidia-offload` draws videos and shaders on the NVIDIA card. The rest is in [Wallpick's README](https://github.com/nazzacode/wallpick); the picker here is Yotland's own, so its keys are the ones in [use.md](use.md).

## Bar

What is on the bar and everything else of the shell stands in one file: `Super+P`, About, "Everything else is in the file". The settings window writes to it too: `~/.config/DankMaterialShell/settings.json`. Yotland puts its version there once, on the first rebuild, and afterwards only updates the sizes and the glass tint in it. A bar you rearranged stays yours. To get the shipped layout back, delete the file and rebuild.

`/etc/yotland/root/bin/design` prints the sizes in use and sets them: `design size +`, `design corner 0`, `design font "Hanken Grotesk"`.

App icons are drawn again as one set: only the mark, quiet colours, all of the same visual size. `yot-logos off` gives you the apps' own back. A logo that came out badly: `yot-logos add NAME FILE`. More in [`logos/README.md`](../desktop/logos/README.md).

Tab logos are picked by the rules in `desktop/hypr/tab-icons.lua`.
