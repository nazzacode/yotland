# greetd + tuigreet. Steps aside when you already run a display manager.
{ config, lib, pkgs, ... }:
let
  cfg = config.yotland;
  dm = config.services.displayManager;
  other = dm.gdm.enable || dm.sddm.enable || dm.ly.enable || dm.dms-greeter.enable || config.services.xserver.displayManager.lightdm.enable;
  sessions = "${dm.sessionData.desktops}/share/wayland-sessions";
in
{
  config = lib.mkIf (cfg.enable && cfg.login.enable && !other) {
    services.greetd = {
      enable = true;
      settings = {
        default_session.command = "${lib.getExe pkgs.tuigreet} --time --remember --remember-session --asterisks --sessions ${sessions}";
        initial_session = lib.mkIf cfg.login.autoLogin {
          user = cfg.user;
          command = pkgs.writeShellScript "yotland-autologin" ''
            exec $(${pkgs.gnugrep}/bin/grep -m1 '^Exec=' ${sessions}/hyprland.desktop | ${pkgs.coreutils}/bin/cut -d= -f2-)
          '';
        };
      };
    };
    security.pam.services.greetd.enableGnomeKeyring = lib.mkDefault true;
  };
}
