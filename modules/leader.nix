# Arpeggio, the leader menu (flake input). Your menu: leader/tree.lua, or ~/.config/yotland/tree.lua if you make one.
# keyd turns a lone Super tap (released within 200 ms, no other key) into F13, which Hyprland sees as XF86Tools.
{ config, lib, yotpkgs, arpeggio, ... }:
let cfg = config.yotland; in
{
  config = lib.mkMerge [
    (lib.mkIf cfg.leader.enable {
      environment.etc."yotland/arpeggio".source = arpeggio;
      environment.systemPackages = [ yotpkgs.quickshell ]; # draws the menu; the bar brings it too, but may be off
    })
    (lib.mkIf cfg.leader.tapSuper {
      services.keyd = {
        enable = true;
        keyboards.default = {
          ids = [ "*" ];
          settings.main.leftmeta = "overloadt2(meta, f13, 200)";
        };
      };
    })
  ];
}
