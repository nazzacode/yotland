# Arpeggio, the letter menu, with the key sheet, the overview and the settings window (desktop/arpeggio). Your menu: leader/tree.lua, or ~/.config/yotland/tree.lua if you make one.
# keyd turns a lone Super tap (released within 400 ms, no other key) into F13, which Hyprland sees as XF86Tools; a second tap
# = Exposé (hypr/taps.lua). Super itself goes out at once, so Super+key has no delay and never counts as a tap.
{ config, lib, yotpkgs, ... }:
let cfg = config.yotland; in
{
  config = lib.mkMerge [
    (lib.mkIf cfg.leader.enable {
      environment.systemPackages = [ yotpkgs.quickshell ]; # draws the menu; the bar brings it too, but may be off
    })
    (lib.mkIf cfg.leader.tapSuper {
      services.keyd = {
        enable = true;
        keyboards.default = {
          ids = [ "*" ];
          settings = {
            global.overload_tap_timeout = 400; # 200 missed unhurried taps
            main.leftmeta = "overload(meta, f13)";
          };
        };
      };
    })
  ];
}
