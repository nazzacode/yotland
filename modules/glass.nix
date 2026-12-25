# Glass plugins, built against the exact Hyprland in use. hypr/glass.lua loads them, once per session.
{ config, lib, yotpkgs, ... }:
let
  cfg = config.yotland;
  inherit (cfg.internal) stack;
in
{
  config = lib.mkIf cfg.glass.enable {
    environment.etc = {
      "yotland/hypr-plugins/hyprglass.so".source = "${stack.hyprglass}/lib/libhyprglass.so";
      "yotland/hypr-plugins/glass-tabs".source = stack.hypr-glass-tabs;
      "yotland/tab-icons".source = "${yotpkgs.simple-icons}/icons";
    };
  };
}
