{ config, lib, yotpkgs, ... }:
let
  inherit (lib) mkOption types;
  cfg = config.yotland;
  part = what: mkOption {
    type = types.bool;
    default = cfg.enable;
    defaultText = lib.literalExpression "config.yotland.enable";
    description = what;
  };
in
{
  options.yotland = {
    enable = lib.mkEnableOption "the Yotland desktop, all parts";

    user = mkOption {
      type = types.str;
      example = "you";
      description = "The account that gets the desktop's files. It must exist in `users.users`.";
    };

    liveDir = mkOption {
      type = types.nullOr types.str;
      default = null;
      internal = true; # for working on Yotland itself: .github/CONTRIBUTING.md
      description = ''
        A checkout of this repository to run from, so that saving a file changes the desktop at once.
        `null` runs a read-only copy from the Nix store.
      '';
    };

    host = {
      keyboard = mkOption { type = types.str; default = "us"; example = "gb"; description = "XKB layout."; };
      keyboardOptions = mkOption { type = types.str; default = ""; example = "caps:escape"; description = "XKB options."; };
      scale = mkOption {
        type = types.either (types.enum [ "auto" ]) types.float;
        default = "auto";
        example = 1.25;
        description = "Scale for every monitor that has no entry in `yotland.host.monitors`.";
      };
      monitors = mkOption {
        type = types.listOf (types.attrsOf types.anything);
        default = [ ];
        example = [{ output = "DP-1"; mode = "preferred"; position = "auto"; scale = 1.5; }];
        description = "Per-monitor rules, passed to Hyprland's `hl.monitor`.";
      };
      profile = mkOption {
        type = types.enum [ "full" "light" "software" ];
        default = "full";
        description = ''
          How much the GPU is asked to do. `light`: fewer blur passes, no shadows, for integrated graphics driving a
          large screen. `software`: no blur, shadows or animations, for virtual machines without a GPU.
        '';
      };
      gaps = mkOption {
        type = types.ints.unsigned;
        default = 82;
        description = "Space between the windows and the screen edge, in logical pixels. Between two windows it is half of that.";
      };
    };

    terminal = {
      enable = part "The Yotland themes for Ghostty. The glass level drives its background.";
      command = mkOption { type = types.str; default = "ghostty"; description = "What `Super+Return` runs."; };
    };
    browser = mkOption { type = types.str; default = "firefox"; description = "Command for the leader's browser entry. It must be in `yotland.programs`, or installed by you."; };
    files = mkOption { type = types.str; default = "nautilus --new-window"; description = "Command for `Super+E`."; };

    layout.enable = part "Tabs first, and the Tabstack layout. Off: Hyprland's dwindle layout, no automatic tabs.";
    glass.enable = part "Glass on the bar, popups and tabs (hyprglass, hypr-glass-tabs).";
    bar.enable = part "The bar, launcher, notifications, lock screen and settings: Dux (DankMaterialShell until 2.0), patched.";
    leader = {
      enable = part "Arpeggio, the leader menu, and the `Super+/` key sheet.";
      tapSuper = mkOption {
        type = types.bool;
        default = cfg.leader.enable;
        defaultText = lib.literalExpression "config.yotland.leader.enable";
        description = "Tapping `Super` alone opens the leader. Uses keyd, which reads every keyboard. Off: `Super+Space` only.";
      };
    };
    wallpaper.enable = part "Wallpick: pictures, videos and shaders as wallpaper, and the `Super+W` picker.";
    rescue.enable = part "Restart on your own config after a crash, rescue keys that work while the compositor hangs, and a log guard.";

    webapps = {
      enable = part "Sites from `yotland.webapps.apps` as their own windows, in the launcher and the leader.";
      browser = mkOption {
        type = types.str;
        default = "chromium";
        description = "Command of a Chromium-family browser; it is started with `--app=<url>`. The default is installed for you. `zen`: windows of the Zen Flatpak, with your logins there; `yotland.zen.enable` sets it.";
      };
      idPrefix = mkOption {
        type = types.str;
        default = "yotland-webapp-";
        internal = true;
        description = "Salt of the ids Zen knows the apps by. Another value makes Zen forget them all.";
      };
      apps = mkOption {
        description = "The web apps, by short name.";
        default = {
          wikipedia = { name = "Wikipedia"; url = "https://en.wikipedia.org/"; };
          maps = { name = "OpenStreetMap"; url = "https://www.openstreetmap.org/"; };
          nixos-search = { name = "NixOS Search"; url = "https://search.nixos.org/packages"; };
        };
        type = types.attrsOf (types.submodule {
          options = {
            name = mkOption { type = types.str; description = "Name in the launcher."; };
            url = mkOption { type = types.str; description = "Page to open."; };
            icon = mkOption { type = types.nullOr types.str; default = null; description = "Icon name, or a path to an image. None: the logo of that name from Simple Icons, else a letter."; };
            keywords = mkOption { type = types.listOf types.str; default = [ ]; description = "Extra search words for the launcher."; };
          };
        });
      };
    };

    zen.enable = mkOption {
      type = types.bool;
      default = false;
      description = ''
        Glass, keys and web apps for the Zen browser, and the Glass Mode extension from its release page. Zen itself you install:
        `flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo`, then
        `flatpak install --user flathub app.zen_browser.zen`. Open it once, close it, open it again.
      '';
    };

    zen.mine = mkOption {
      type = types.listOf (types.listOf types.str);
      default = [ ];
      example = [ [ "My site" "https://example.org/" ] ];
      description = "Your own pages, `[ name address ]` each: the folder Projects on Zen's new tab page. Made once; after that they are bookmarks like any other.";
    };

    zen.policies = mkOption {
      type = types.attrsOf types.anything;
      default = { };
      example = { DisableTelemetry = true; };
      description = "More [policies](https://mozilla.github.io/policy-templates/) for Zen, beside the one that fetches Glass Mode: extensions to install or block, bookmarks.";
    };

    todo.enable = mkOption {
      type = types.bool;
      default = false;
      description = ''
        What is next, from [Linear](https://linear.app), on the wallpaper of an empty workspace. It asks Linear every five minutes
        for the tasks assigned to you and changes nothing there. It needs your own key in `~/.config/yotland/linear.key`.
      '';
    };

    ask.model = mkOption {
      type = types.nullOr types.str;
      default = null;
      description = ''
        Answers in `Super+D`: which model of the [Anthropic API](https://platform.claude.com/docs/en/models/overview) gives them.
        None: off. What you type is sent there once it has three words, and billed to your own key in `~/.config/yotland/ask.key`.
      '';
    };

    dictation = {
      enable = mkOption {
        type = types.bool;
        default = false;
        description = ''
          `Super+S`, speak, `Super+S`: the words are typed where the cursor is. [voxtype](https://github.com/peteonrails/voxtype) does it
          on this computer, no account needed. The speech model you fetch once: `voxtype setup --download --model base.en`.
        '';
      };
      model = mkOption {
        type = types.str;
        default = "base.en";
        example = "small";
        description = "Whisper model. Names that end in `.en` know English only, the others guess the language. `small` hears better than `base` and is slower.";
      };
    };

    login = {
      enable = part "A small text login screen (greetd). Turned off by itself when another display manager is on.";
      autoLogin = mkOption { type = types.bool; default = false; description = "Start the desktop at boot without asking for a password."; };
    };

    help.enable = mkOption {
      type = types.bool;
      default = false;
      description = ''
        "Help and repair" in the launcher (`yotland-help`): get online, write a report, ask Claude, update, let a friend in.
        Brings Claude Code (not free software), Git, Tailscale, drivers for older Broadcom Wi-Fi, and internet from an iPhone
        by cable. `ssh` takes keys only and answers only through Tailscale; nobody gets in until you say so.
      '';
    };

    updates.enable = mkOption {
      type = types.bool;
      default = cfg.help.enable;
      defaultText = lib.literalExpression "config.yotland.help.enable";
      description = ''
        Says when a newer Yotland is on GitHub, once a day at most, with a button that installs it; the menu behind the mark in the
        bar has it too. Nothing is installed by itself. It asks github.com a minute after login and every six hours, and needs
        Yotland in `/etc/nixos/flake.nix` as an input named `yotland`, the way the installer writes it.
      '';
    };

    hyprland.resizePatch = mkOption {
      type = types.bool;
      default = false;
      description = ''
        Grab the border of a tiled window itself with the mouse. This compiles a patched Hyprland, 15 minutes to an hour.
        Off, Hyprland comes ready-made from the NixOS cache, and `Super` + right-drag inside a window moves its nearest border.
      '';
    };

    internal = mkOption { type = types.raw; internal = true; readOnly = true; description = "Shared values."; };
  };

  config.yotland.internal = {
    stack = if cfg.hyprland.resizePatch then yotpkgs else yotpkgs.stock;
    home = config.users.users.${cfg.user}.home;
    any = lib.any (p: cfg.${p}.enable) [ "layout" "glass" "bar" "leader" "wallpaper" "rescue" "terminal" "webapps" ];
  };
}
