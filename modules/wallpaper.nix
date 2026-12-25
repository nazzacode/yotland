# Wallpick: the picker and what plays the wallpaper (flake input). Started by bin/wallpaper at login.
{ config, lib, yotpkgs, ... }:
{
  config = lib.mkIf config.yotland.wallpaper.enable { environment.systemPackages = [ yotpkgs.wallpick ]; };
}
