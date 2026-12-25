# DankMaterialShell, patched (pkgs/dms-shell.nix). Its settings file is written by the shell itself, so it is seeded once
# from dms/settings.json and yours from then on; design tokens and the glass level keep updating their own keys.
{ config, lib, pkgs, yotpkgs, yotland-root, ... }:
let
  cfg = config.yotland;
  hyprctl = "${cfg.internal.stack.hyprland}/bin/hyprctl";
in
{
  config = lib.mkIf cfg.bar.enable {
    programs.dms-shell = {
      enable = true;
      package = yotpkgs.dms-shell;
      systemd.enable = false; # hypr/hyprland.lua starts it, so it never runs inside another desktop
      plugins = {
        glassLevel.src = yotland-root + "/dms/plugins/glassLevel";
        dankHyprlandWindows.src = "${yotpkgs.dms-plugins}/DankHyprlandWindows";
      };
    };

    # The shell writes its colours for Hyprland before its own colour file, so that reload still sees the old mode.
    # Reload once more when the colour file lands.
    systemd.user.paths.yotland-mode-reload = {
      wantedBy = [ "default.target" ];
      pathConfig.PathChanged = "%h/.cache/DankMaterialShell/dms-colors.json";
    };
    systemd.user.services.yotland-mode-reload = {
      serviceConfig.Type = "oneshot";
      script = ''
        for s in "$XDG_RUNTIME_DIR"/hypr/*/.socket.sock; do
          [ -S "$s" ] && ${hyprctl} -i "$(basename "$(dirname "$s")")" reload || true
        done
      '';
    };

    home-manager.users.${cfg.user} = { lib, config, ... }: {
      home.activation.yotlandBar = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        dms=${config.xdg.configHome}/DankMaterialShell
        run mkdir -p "$dms"
        seed() { [ -e "$dms/$2" ] || run install -m644 "$1" "$dms/$2"; }
        seed ${yotland-root}/dms/settings.json settings.json
        seed ${pkgs.writeText "plugin_settings.json" (builtins.toJSON { glassLevel.enabled = true; dankHyprlandWindows.enabled = true; })} plugin_settings.json
        seed /dev/null .firstlaunch # no welcome window, no release notes
        seed /dev/null .changelog-${lib.versions.majorMinor yotpkgs.dms-shell.version}
      '';
    };
  };
}
