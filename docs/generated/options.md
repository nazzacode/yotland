# Options

Generated from `modules/options.nix`. Do not edit.

## yotland.enable

Whether to enable the Yotland desktop, all parts.

*Type:*
boolean

*Default:*

```nix
false
```

*Example:*

```nix
true
```

## yotland.ask.model

Answers in ` Super+D `: which model of the [Anthropic API](https://platform.claude.com/docs/en/models/overview) gives them.
None: off. What you type is sent there once it has three words, and billed to your own key in ` ~/.config/yotland/ask.key `.

*Type:*
null or string

*Default:*

```nix
null
```

## yotland.bar.enable

The bar, launcher, notifications, lock screen and settings: Dux (DankMaterialShell until 2.0), patched.

*Type:*
boolean

*Default:*

```nix
config.yotland.enable
```

## yotland.browser

Command for the leader’s browser entry. It must be in ` yotland.programs `, or installed by you.

*Type:*
string

*Default:*

```nix
"firefox"
```

## yotland.dictation.enable

` Super+S `, speak, ` Super+S `: the words are typed where the cursor is. [voxtype](https://github.com/peteonrails/voxtype) does it
on this computer, no account needed. The speech model you fetch once: ` voxtype setup --download --model base.en `.

*Type:*
boolean

*Default:*

```nix
false
```

## yotland.dictation.model

Whisper model. Names that end in ` .en ` know English only, the others guess the language. ` small ` hears better than ` base ` and is slower.

*Type:*
string

*Default:*

```nix
"base.en"
```

*Example:*

```nix
"small"
```

## yotland.files

Command for ` Super+E `.

*Type:*
string

*Default:*

```nix
"nautilus --new-window"
```

## yotland.glass.enable

Glass on the bar, popups and tabs (hyprglass, hypr-glass-tabs).

*Type:*
boolean

*Default:*

```nix
config.yotland.enable
```

## yotland.help.enable

“Help and repair” in the launcher (` yotland-help `): get online, write a report, ask Claude, update, let a friend in.
Brings Claude Code (not free software), Git, Tailscale, drivers for older Broadcom Wi-Fi, and internet from an iPhone
by cable. ` ssh ` takes keys only and answers only through Tailscale; nobody gets in until you say so.

*Type:*
boolean

*Default:*

```nix
false
```

## yotland.host.gaps

Space between the windows and the screen edge, in logical pixels. Between two windows it is half of that.

*Type:*
unsigned integer, meaning >=0

*Default:*

```nix
82
```

## yotland.host.keyboard

XKB layout.

*Type:*
string

*Default:*

```nix
"us"
```

*Example:*

```nix
"gb"
```

## yotland.host.keyboardOptions

XKB options.

*Type:*
string

*Default:*

```nix
""
```

*Example:*

```nix
"caps:escape"
```

## yotland.host.monitors

Per-monitor rules, passed to Hyprland’s ` hl.monitor `.

*Type:*
list of attribute set of anything

*Default:*

```nix
[ ]
```

*Example:*

```nix
[
  {
    mode = "preferred";
    output = "DP-1";
    position = "auto";
    scale = 1.5;
  }
]
```

## yotland.host.profile

How much the GPU is asked to do. ` light `: fewer blur passes, no shadows, for integrated graphics driving a
large screen. ` software `: no blur, shadows or animations, for virtual machines without a GPU.

*Type:*
one of “full”, “light”, “software”

*Default:*

```nix
"full"
```

## yotland.host.scale

Scale for every monitor that has no entry in ` yotland.host.monitors `.

*Type:*
value “auto” (singular enum) or floating point number

*Default:*

```nix
"auto"
```

*Example:*

```nix
1.25
```

## yotland.hyprland.resizePatch

Grab the border of a tiled window itself with the mouse. This compiles a patched Hyprland, 15 minutes to an hour.
Off, Hyprland comes ready-made from the NixOS cache, and ` Super ` + right-drag inside a window moves its nearest border.

*Type:*
boolean

*Default:*

```nix
false
```

## yotland.layout.enable

Tabs first, and the Tabstack layout. Off: Hyprland’s dwindle layout, no automatic tabs.

*Type:*
boolean

*Default:*

```nix
config.yotland.enable
```

## yotland.leader.enable

Arpeggio, the leader menu, and the ` Super+/ ` key sheet.

*Type:*
boolean

*Default:*

```nix
config.yotland.enable
```

## yotland.leader.tapSuper

Tapping ` Super ` alone opens the leader. Uses keyd, which reads every keyboard. Off: ` Super+Space ` only.

*Type:*
boolean

*Default:*

```nix
config.yotland.leader.enable
```

## yotland.login.enable

A small text login screen (greetd). Turned off by itself when another display manager is on.

*Type:*
boolean

*Default:*

```nix
config.yotland.enable
```

## yotland.login.autoLogin

Start the desktop at boot without asking for a password.

*Type:*
boolean

*Default:*

```nix
false
```

## yotland.programs

The programs that come with the desktop. Setting it replaces the list; to add to it, use ` environment.systemPackages `.

*Type:*
list of package

*Default:*

```nix
with pkgs; [ firefox ghostty nautilus gnome-text-editor loupe papers mpv gnome-calculator ]
```

*Example:*

```nix
with pkgs; [ firefox ghostty nautilus libreoffice ]
```

## yotland.rescue.enable

Restart on your own config after a crash, rescue keys that work while the compositor hangs, and a log guard.

*Type:*
boolean

*Default:*

```nix
config.yotland.enable
```

## yotland.terminal.enable

The Yotland themes for Ghostty. The glass level drives its background.

*Type:*
boolean

*Default:*

```nix
config.yotland.enable
```

## yotland.terminal.command

What ` Super+Return ` runs.

*Type:*
string

*Default:*

```nix
"ghostty"
```

## yotland.todo.enable

What is next, from [Linear](https://linear.app), on the wallpaper of an empty workspace. It asks Linear every five minutes
for the tasks assigned to you and changes nothing there. It needs your own key in ` ~/.config/yotland/linear.key `.

*Type:*
boolean

*Default:*

```nix
false
```

## yotland.updates.enable

Says when a newer Yotland is on GitHub, once a day at most, with a button that installs it; the menu behind the mark in the
bar has it too. Nothing is installed by itself. It asks github.com a minute after login and every six hours, and needs
Yotland in ` /etc/nixos/flake.nix ` as an input named ` yotland `, the way the installer writes it.

*Type:*
boolean

*Default:*

```nix
config.yotland.help.enable
```

## yotland.user

The account that gets the desktop’s files. It must exist in ` users.users `.

*Type:*
string

*Example:*

```nix
"you"
```

## yotland.wallpaper.enable

Wallpick: pictures, videos and shaders as wallpaper, and the ` Super+W ` picker.

*Type:*
boolean

*Default:*

```nix
config.yotland.enable
```

## yotland.webapps.enable

Sites from ` yotland.webapps.apps ` as their own windows, in the launcher and the leader.

*Type:*
boolean

*Default:*

```nix
config.yotland.enable
```

## yotland.webapps.apps

The web apps, by short name.

*Type:*
attribute set of (submodule)

*Default:*

```nix
{
  maps = {
    name = "OpenStreetMap";
    url = "https://www.openstreetmap.org/";
  };
  nixos-search = {
    name = "NixOS Search";
    url = "https://search.nixos.org/packages";
  };
  wikipedia = {
    name = "Wikipedia";
    url = "https://en.wikipedia.org/";
  };
}
```

## yotland.webapps.apps.<name>.icon

Icon name, or a path to an image. None: the logo of that name from Simple Icons, else a letter.

*Type:*
null or string

*Default:*

```nix
null
```

## yotland.webapps.apps.<name>.keywords

Extra search words for the launcher.

*Type:*
list of string

*Default:*

```nix
[ ]
```

## yotland.webapps.apps.<name>.name

Name in the launcher.

*Type:*
string

## yotland.webapps.apps.<name>.url

Page to open.

*Type:*
string

## yotland.webapps.browser

Command of a Chromium-family browser; it is started with ` --app=<url> `. The default is installed for you. ` zen `: windows of the Zen Flatpak, with your logins there; ` yotland.zen.enable ` sets it.

*Type:*
string

*Default:*

```nix
"chromium"
```

## yotland.zen.enable

Glass, keys and web apps for the Zen browser, and the Glass Mode extension from its release page. Zen itself you install:
` flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo `, then
` flatpak install --user flathub app.zen_browser.zen `. Open it once, close it, open it again.

*Type:*
boolean

*Default:*

```nix
false
```

## yotland.zen.mine

Your own pages, ` [ name address ] ` each: the folder Projects on Zen’s new tab page. Made once; after that they are bookmarks like any other.

*Type:*
list of list of string

*Default:*

```nix
[ ]
```

*Example:*

```nix
[
  [
    "My site"
    "https://example.org/"
  ]
]
```

## yotland.zen.policies

More [policies](https://mozilla.github.io/policy-templates/) for Zen, beside the one that fetches Glass Mode: extensions to install or block, bookmarks.

*Type:*
attribute set of anything

*Default:*

```nix
{ }
```

*Example:*

```nix
{
  DisableTelemetry = true;
}
```

