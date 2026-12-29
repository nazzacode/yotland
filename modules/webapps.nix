# Web apps: a window per site, no browser around it, one desktop entry each. Two lists, one result: yotland.webapps.apps here,
# and `webapp add <url>` without a rebuild (desktop/webapps). browser = "zen": windows of the Zen Flatpak, which can be glass.
{ config, lib, pkgs, yotpkgs, ... }:
let
  cfg = config.yotland;
  w = cfg.webapps;
  zen = w.browser == "zen";
  tools = pkgs.callPackage ../pkgs/webapps.nix { inherit (yotpkgs) yot-logos; inherit (w) browser apps idPrefix; };
  # window class Chromium gives an --app window: chrome-<host>_<path with / as _>-Default
  class = url:
    let m = builtins.match "https?://([^/]+)(/[^?#]*)?.*" url;
        path = builtins.elemAt m 1;
    in "chrome-${builtins.elemAt m 0}_${lib.replaceStrings [ "/" ] [ "_" ] (if path == null then "/" else path)}-Default";
in
{
  config = lib.mkIf w.enable {
    assertions = [{
      assertion = !zen || lib.all (s: builtins.match "[a-z0-9]+(-[a-z0-9]+)*" s != null) (lib.attrNames w.apps);
      message = "yotland.webapps.apps: with Zen a short name is a-z, 0-9 and single dashes.";
    }];
    environment.systemPackages = [ tools.webapp ] ++ lib.optional zen tools.zen-webapp ++ lib.optional (w.browser == "chromium") pkgs.chromium;
    environment.etc."yotland/webapps.lua".text = "return " + lib.generators.toLua { } (lib.mapAttrs (_: a: a.name) w.apps) + "\n";
    home-manager.users.${cfg.user} = { lib, ... }: {
      xdg.desktopEntries = lib.mapAttrs' (slug: a: lib.nameValuePair "webapp-${slug}" {
        inherit (a) name;
        icon = if a.icon != null then a.icon else "webapp-${slug}"; # no such icon: yot-logos draws one
        exec = if zen then "zen-webapp ${slug}" else "${w.browser} \"--app=${lib.replaceStrings [ "%" ] [ "%%" ] a.url}\""; # quoted: # ? & are reserved in Exec, and fail the build
        categories = [ "Network" ];
        settings = { StartupWMClass = if zen then "webapp-${slug}" else class a.url; }
          // lib.optionalAttrs (a.keywords != [ ]) { Keywords = lib.concatStringsSep ";" a.keywords + ";"; };
      }) w.apps;
      # entries of added apps in step with the list; Zen's own list, which it reads at its next start
      home.activation.yotlandWebapps = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run ${lib.getExe tools.webapp} sync || true
        ${lib.optionalString zen "run ${lib.getExe tools.zen-webapp} --sync || true"}
      '';
    };
  };
}
