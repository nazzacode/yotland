# livewall (engine) + wallpick (picker).
{ config, lib, yotpkgs, ... }:
let cfg = config.yotland; in
{
  config = lib.mkIf cfg.wallpaper.enable {
    environment.systemPackages = [ yotpkgs.livewall yotpkgs.wallpick ];
  };
}
