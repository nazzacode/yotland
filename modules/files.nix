# Files and PDFs in the desktop's own glass: an extension for Nautilus (files/glass.py), page colours for zathura (pdf/zathurarc), if you add it: yotland.programs, or environment.systemPackages.
# Both follow the glass level, light and dark and the wallpaper's colour without a restart (bin/glass-level writes what they read).
{ config, lib, pkgs, ... }:
let cfg = config.yotland; in
{
  config = lib.mkIf (cfg.enable && cfg.glass.enable) {
    environment.systemPackages = [ pkgs.nautilus-python ];
    environment.pathsToLink = [ "/share/nautilus-python/extensions" ];
    environment.sessionVariables.NAUTILUS_4_EXTENSION_DIR = lib.mkDefault "${config.system.path}/lib/nautilus/extensions-4";
    home-manager.users.${cfg.user} = { config, ... }:
      let live = p: lib.mkDefault (config.lib.file.mkOutOfStoreSymlink "/etc/yotland/root/${p}"); in
      {
        xdg.configFile."zathura/zathurarc".source = live "pdf/zathurarc";
        xdg.dataFile."nautilus-python/extensions/yotland-glass.py".source = live "files/glass.py";
        xdg.dataFile."icons/Yotland-folders".source = live "files/icons/Yotland-folders";
        xdg.dataFile."icons/Yotland-folders-light".source = live "files/icons/Yotland-folders-light";
      };
  };
}
