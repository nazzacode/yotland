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

## yotland.bar.enable

The bar, launcher, notifications, lock screen and settings: DankMaterialShell, patched.

*Type:*
boolean

*Default:*

```nix
config.yotland.enable
```

## yotland.browser

Command for the leader’s browser entry. Installing it is up to you.

*Type:*
string

*Default:*

```nix
"firefox"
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

## yotland.host.gaps.innerHorizontal

Logical pixels.

*Type:*
unsigned integer, meaning >=0

*Default:*

```nix
40
```

## yotland.host.gaps.innerVertical

Logical pixels.

*Type:*
unsigned integer, meaning >=0

*Default:*

```nix
40
```

## yotland.host.gaps.outerHorizontal

Logical pixels.

*Type:*
unsigned integer, meaning >=0

*Default:*

```nix
82
```

## yotland.host.gaps.outerVertical

Logical pixels.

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

Build Hyprland with the patch that lets the mouse resize tiled windows in Colonnade. Without it Hyprland comes from
the NixOS cache instead of being compiled, and tiled windows resize from the keyboard only.

*Type:*
boolean

*Default:*

```nix
true
```

## yotland.layout.enable

Tabs first, and the Colonnade layout. Off: Hyprland’s dwindle layout, no automatic tabs.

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

## yotland.liveDir

A checkout of this repository to run from, so that saving a file changes the desktop at once.
` null ` runs a read-only copy from the Nix store.

*Type:*
null or string

*Default:*

```nix
null
```

*Example:*

```nix
"/home/you/src/yotland"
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

## yotland.rescue.enable

Restart on your own config after a crash, rescue keys that work while the compositor hangs, and a log guard.

*Type:*
boolean

*Default:*

```nix
config.yotland.enable
```

## yotland.terminal.enable

Ghostty with the Yotland themes. The glass level drives its background.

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

## yotland.user

The account that gets the desktop’s files. It must exist in ` users.users `.

*Type:*
string

*Example:*

```nix
"you"
```

## yotland.wallpaper.enable

Live wallpapers (video and shaders) and the ` Super+W ` picker.

*Type:*
boolean

*Default:*

```nix
config.yotland.enable
```

## yotland.wallpaper.default

Wallpaper used until you pick one.

*Type:*
string

*Default:*

```nix
"/etc/yotland/root/shaders/aurora.glsl"
```

## yotland.wallpaper.dir

Folder with your own ` live/ ` videos and ` static/ ` images. ` null ` means ` ~/Pictures/wallpapers `.

*Type:*
null or string

*Default:*

```nix
null
```

*Example:*

```nix
"/home/you/Pictures/wallpapers"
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

Icon name, or a path to an image.

*Type:*
string

*Default:*

```nix
"web-browser"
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

Command of a Chromium-family browser; it is started with ` --app=<url> `. The default is installed for you.

*Type:*
string

*Default:*

```nix
"chromium"
```

