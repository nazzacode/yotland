# Zen (the Flatpak): glass, keys, web apps. Nothing happens until Zen is there; it is not installed for you.
{ config, lib, pkgs, ... }:
let cfg = config.yotland;
in
{
  config = lib.mkIf cfg.zen.enable {
    environment.etc."yotland/zen-mine.json" = lib.mkIf (cfg.zen.mine != [ ]) { text = builtins.toJSON cfg.zen.mine; };
    environment.etc."yotland/zen-policies.json" = lib.mkIf (cfg.zen.policies != { }) {
      text = builtins.toJSON (lib.recursiveUpdate (lib.importJSON ../desktop/zen/policies.json) { inherit (cfg.zen) policies; });
    };
    services.flatpak.enable = lib.mkDefault true;
    yotland.webapps.browser = lib.mkDefault "zen";
    yotland.browser = lib.mkDefault "flatpak run app.zen_browser.zen";
    # at login, after an install or update (a fresh program folder), and when Zen made its profile
    systemd.user.paths.yotland-zen = {
      wantedBy = [ "default.target" ];
      pathConfig.PathChanged = [ "%h/.local/share/flatpak/.changed" "%h/.var/app/app.zen_browser.zen/.zen/profiles.ini" ];
    };
    systemd.user.services.yotland-zen = {
      wantedBy = [ "default.target" ];
      path = with pkgs; [ bash gawk python3 diffutils ];
      serviceConfig.Type = "oneshot";
      script = ''
        bash /etc/yotland/root/bin/zen-skin
        z=/run/current-system/sw/bin/zen-webapp # not there: another browser runs the web apps
        [ ! -x $z ] || $z --sync || true
      '';
    };
    home-manager.users.${cfg.user} = { lib, ... }: {
      home.activation.yotlandZen = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        PATH=${lib.makeBinPath (with pkgs; [ gawk python3 diffutils ])}:$PATH run bash /etc/yotland/root/bin/zen-skin || true
      '';
    };
  };
}
