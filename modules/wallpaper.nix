# livewall (engine) + wallpick (picker).
{ config, lib, yotpkgs, ... }:
let cfg = config.yotland; in
{
  config = lib.mkIf cfg.wallpaper.enable {
    environment.systemPackages = [ yotpkgs.livewall yotpkgs.wallpick ];
    environment.sessionVariables = {
      YOTLAND_WALLPAPER = cfg.wallpaper.default;
    } // lib.optionalAttrs (cfg.wallpaper.dir != null) { YOTLAND_WALLPAPERS = cfg.wallpaper.dir; };
  };
}
