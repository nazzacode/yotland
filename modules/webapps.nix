# Web apps: a Chromium window per site, no browser chrome, one desktop entry each.
{ config, lib, pkgs, ... }:
let
  cfg = config.yotland;
  w = cfg.webapps;
  # window class Chromium gives an --app window: chrome-<host>_<path with / as _>-Default
  class = url:
    let m = builtins.match "https?://([^/]+)(/[^?#]*)?.*" url;
        path = builtins.elemAt m 1;
    in "chrome-${builtins.elemAt m 0}_${lib.replaceStrings [ "/" ] [ "_" ] (if path == null then "/" else path)}-Default";
in
{
  config = lib.mkIf w.enable {
    environment.systemPackages = lib.optional (w.browser == "chromium") pkgs.chromium;
    environment.etc."yotland/webapps.lua".text = "return " + lib.generators.toLua { } (lib.mapAttrs (_: a: a.name) w.apps) + "\n";
    home-manager.users.${cfg.user}.xdg.desktopEntries = lib.mapAttrs' (slug: a: lib.nameValuePair "webapp-${slug}" {
      inherit (a) name;
      icon = if a.icon != null then a.icon else "webapp-${slug}"; # no such icon: yot-logos draws one
      exec = "${w.browser} \"--app=${lib.replaceStrings [ "%" ] [ "%%" ] a.url}\""; # quoted: # ? & are reserved in Exec, and fail the build
      categories = [ "Network" ];
      settings = { StartupWMClass = class a.url; } // lib.optionalAttrs (a.keywords != [ ]) { Keywords = lib.concatStringsSep ";" a.keywords + ";"; };
    }) w.apps;
  };
}
