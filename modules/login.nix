# greetd + tuigreet. Steps aside when you already run a display manager.
{ config, lib, pkgs, ... }:
let
  cfg = config.yotland;
  dm = config.services.displayManager;
  other = dm.gdm.enable || dm.sddm.enable || dm.ly.enable || dm.dux-greeter.enable || config.services.xserver.displayManager.lightdm.enable;
  # Hyprland also ships an entry that needs uwsm, which is not installed: choosing it drops you back at the login
  sessions = pkgs.runCommand "yotland-sessions" { } ''
    mkdir $out; cp ${dm.sessionData.desktops}/share/wayland-sessions/*.desktop $out; rm -f $out/hyprland-uwsm.desktop
  '';
  start = pkgs.writeShellScript "yotland-session" ''
    exec $(${pkgs.gnugrep}/bin/grep -m1 '^Exec=' ${sessions}/hyprland.desktop | ${pkgs.coreutils}/bin/cut -d= -f2-)
  '';
in
{
  config = lib.mkIf (cfg.enable && cfg.login.enable && !other) {
    services.greetd = {
      enable = true;
      settings = {
        default_session.command = "${lib.getExe pkgs.tuigreet} --greeting 'Yotland. Your user name, Enter, then your password' --time --remember --remember-session --asterisks --cmd ${start} --sessions ${sessions}";
        initial_session = lib.mkIf cfg.login.autoLogin {
          user = cfg.user;
          command = start;
        };
      };
    };
    security.pam.services.greetd.enableGnomeKeyring = lib.mkDefault true;
  };
}
