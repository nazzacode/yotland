# Ghostty. The themes are copied, not linked: the glass level rewrites their background.
{ config, lib, pkgs, yotland-root, ... }:
let cfg = config.yotland; in
{
  config = lib.mkIf cfg.terminal.enable {
    environment.systemPackages = [ pkgs.ghostty ];
    home-manager.users.${cfg.user} = { lib, config, ... }: {
      xdg.configFile."ghostty/config".source = lib.mkDefault (config.lib.file.mkOutOfStoreSymlink "/etc/yotland/root/ghostty/config");
      home.activation.yotlandTerminal = lib.hm.dag.entryAfter [ "writeBoundary" "linkGeneration" ] ''
        themes=${config.xdg.configHome}/ghostty/themes
        run mkdir -p "$themes"
        for t in dark light; do
          [ -e "$themes/yotland-$t" ] || run install -m644 ${yotland-root}/ghostty/themes/yotland-$t "$themes/yotland-$t"
        done
      '';
    };
  };
}
