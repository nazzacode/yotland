# A line on the right when a newer Yotland is there, and "Update" in the menu behind the mark. You press; it never installs by itself.
{ config, lib, pkgs, ... }:
let
  cfg = config.yotland;
  tool = pkgs.writeShellApplication {
    name = "nix-sync"; # the menu calls it by this name (desktop/dms/plugins/yotlandMenu)
    runtimeInputs = with pkgs; [ curl jq coreutils findutils util-linux libnotify less ];
    inheritPath = true; # yotland-help, systemctl
    runtimeEnv.YOTLAND_TERMINAL = cfg.terminal.command;
    text = builtins.readFile ../scripts/yotland-update.sh;
  };
in
{
  config = lib.mkIf cfg.updates.enable {
    environment.systemPackages = [ tool ];
    systemd.user.services.nix-sync = {
      description = "Is there a newer Yotland?";
      unitConfig.ConditionUser = "!@system"; # not for the login screen's own user
      environment.PATH = lib.mkForce "/run/wrappers/bin:/run/current-system/sw/bin:/etc/profiles/per-user/%u/bin";
      serviceConfig = { Type = "oneshot"; ExecStart = "${lib.getExe tool} check"; };
    };
    systemd.user.timers.nix-sync = {
      wantedBy = [ "timers.target" ];
      timerConfig = { OnStartupSec = "1min"; OnUnitActiveSec = "6h"; };
    };
  };
}
