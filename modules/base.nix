# Files every part reads: the runtime tree and this machine's settings, at fixed paths under /etc/yotland.
{ config, lib, pkgs, yotland-root, yotland-version, tabstack, ... }:
let
  cfg = config.yotland;
  h = cfg.host;
  parts = lib.genAttrs [ "layout" "glass" "bar" "leader" "wallpaper" "rescue" "webapps" ] (p: cfg.${p}.enable);
  settings = {
    inherit parts;
    inherit (h) keyboard scale profile monitors;
    keyboard_options = h.keyboardOptions;
    gaps = { iv = h.gaps / 2; v = h.gaps; ih = h.gaps / 2; h = h.gaps; };
    terminal = cfg.terminal.command;
    inherit (cfg) browser files;
    dictation = cfg.dictation.enable;
    tap_super = cfg.leader.tapSuper;
    webapps = lib.optionals cfg.webapps.enable (lib.mapAttrsToList (slug: a: { inherit slug; inherit (a) name; }) cfg.webapps.apps);
  };
  started = lib.filter (p: cfg.${p}.enable) [ "layout" "glass" "bar" "leader" ]; # started by hypr/hyprland.lua
  lua = v: "return " + lib.generators.toLua { } v + "\n";
in
{
  config = lib.mkIf cfg.internal.any {
    warnings = lib.optional (!cfg.enable && started != [ ])
      "yotland: these parts run only inside the Yotland session, which is off: ${lib.concatStringsSep ", " started}. Set yotland.enable = true and turn off the parts you do not want.";
    environment.etc."yotland/root".source = if cfg.liveDir == null then yotland-root else cfg.liveDir;
    environment.etc."yotland/version".text = yotland-version + "\n"; # what the logo menu shows
    environment.etc."yotland/tabstack".source = tabstack; # flake input: the layout and the scratch layer
    environment.etc."yotland/settings.lua".text = lua settings;
    environment.systemPackages = with pkgs; [ python3 libnotify ]; # bin/ helpers

    home-manager = {
      useGlobalPkgs = lib.mkDefault true;
      useUserPackages = lib.mkDefault true;
      backupFileExtension = lib.mkDefault "before-yotland";
      users.${cfg.user}.home.stateVersion = lib.mkDefault config.system.stateVersion;
    };
  };
}
