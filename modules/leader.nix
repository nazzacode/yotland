# Arpeggio, the leader menu (flake input). Your menu: leader/tree.lua, or ~/.config/yotland/tree.lua if you make one.
# keyd turns a lone Super tap (released within 200 ms, no other key) into F13, which Hyprland sees as XF86Tools.
{ config, lib, pkgs, arpeggio, ... }:
let cfg = config.yotland; in
{
  config = lib.mkMerge [
    (lib.mkIf cfg.leader.enable {
      environment.etc."yotland/arpeggio".source = arpeggio;
      environment.systemPackages = [ config.programs.dms-shell.quickshell.package ]; # draws the menu; the bar brings it too, but may be off
    })
    (lib.mkIf (cfg.enable && cfg.leader.enable) {
      # first login only: nothing on an empty desktop says that Super opens the menu. The path appears when the config has loaded
      environment.systemPackages = [ pkgs.libnotify ];
      systemd.user.paths.yotland-welcome = {
        wantedBy = [ "default.target" ];
        unitConfig.ConditionPathExists = "!%h/.local/state/yotland/welcomed";
        pathConfig.PathExists = "%h/.local/state/arpeggio/keys.json";
      };
      systemd.user.services.yotland-welcome = {
        unitConfig.ConditionPathExists = "!%h/.local/state/yotland/welcomed";
        serviceConfig = { Type = "oneshot"; RemainAfterExit = true; };
        path = [ pkgs.libnotify pkgs.coreutils pkgs.gnugrep cfg.internal.stack.hyprland ];
        # the shell files a message that comes in its first seconds without showing it → wait for the bar, then a little more.
        # No bar after two minutes: again at the next login
        script = ''
          for _ in $(seq 60); do
            sleep 2
            sig=$(ls -t "$XDG_RUNTIME_DIR/hypr" 2>/dev/null | head -1)
            [ -n "$sig" ] && hyprctl -i "$sig" layers 2>/dev/null | grep -q dms:bar || continue
            sleep 8
            notify-send -a Yotland -u critical "${if cfg.leader.tapSuper then "Tap Super" else "Press Super+Space"} for the menu" "Super+/ shows every key" || continue
            mkdir -p ~/.local/state/yotland; touch ~/.local/state/yotland/welcomed; exit 0
          done
        '';
      };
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
