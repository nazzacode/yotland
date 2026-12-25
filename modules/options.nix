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
  px = default: mkOption { type = types.ints.unsigned; inherit default; description = "Logical pixels."; };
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
      example = "/home/you/src/yotland";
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
      gaps = {
        innerVertical = px 40;
        outerVertical = px 82;
        innerHorizontal = px 40;
        outerHorizontal = px 82;
      };
    };

    terminal = {
      enable = part "Ghostty with the Yotland themes. The glass level drives its background.";
      command = mkOption { type = types.str; default = "ghostty"; description = "What `Super+Return` runs."; };
    };
    browser = mkOption { type = types.str; default = "firefox"; description = "Command for the leader's browser entry. Installing it is up to you."; };
    files = mkOption { type = types.str; default = "nautilus --new-window"; description = "Command for `Super+E`."; };

    layout.enable = part "Tabs first, and the Colonnade layout. Off: Hyprland's dwindle layout, no automatic tabs.";
    glass.enable = part "Glass on the bar, popups and tabs (hyprglass, hypr-glass-tabs).";
    bar.enable = part "The bar, launcher, notifications, lock screen and settings: DankMaterialShell, patched.";
    leader = {
      enable = part "Arpeggio, the leader menu, and the `Super+/` key sheet.";
      tapSuper = mkOption {
        type = types.bool;
        default = cfg.leader.enable;
        defaultText = lib.literalExpression "config.yotland.leader.enable";
        description = "Tapping `Super` alone opens the leader. Uses keyd, which reads every keyboard. Off: `Super+Space` only.";
      };
    };
    wallpaper = {
      enable = part "Live wallpapers (video and shaders) and the `Super+W` picker.";
      dir = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "/home/you/Pictures/wallpapers";
        description = "Folder with your own `live/` videos and `static/` images. `null` means `~/Pictures/wallpapers`.";
      };
      default = mkOption {
        type = types.str;
        default = "/etc/yotland/root/shaders/aurora.glsl";
        description = "Wallpaper used until you pick one.";
      };
    };
    rescue.enable = part "Restart on your own config after a crash, rescue keys that work while the compositor hangs, and a log guard.";

    webapps = {
      enable = part "Sites from `yotland.webapps.apps` as their own windows, in the launcher and the leader.";
      browser = mkOption {
        type = types.str;
        default = "chromium";
        description = "Command of a Chromium-family browser; it is started with `--app=<url>`. The default is installed for you.";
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
            icon = mkOption { type = types.str; default = "web-browser"; description = "Icon name, or a path to an image."; };
            keywords = mkOption { type = types.listOf types.str; default = [ ]; description = "Extra search words for the launcher."; };
          };
        });
      };
    };

    login = {
      enable = part "A small text login screen (greetd). Turned off by itself when another display manager is on.";
      autoLogin = mkOption { type = types.bool; default = false; description = "Start the desktop at boot without asking for a password."; };
    };

    hyprland.resizePatch = mkOption {
      type = types.bool;
      default = true;
      description = ''
        Build Hyprland with the patch that lets the mouse resize tiled windows in Colonnade. Without it Hyprland comes from
        the NixOS cache instead of being compiled, and tiled windows resize from the keyboard only.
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
