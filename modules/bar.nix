# The shell: Dux 1.6.2, named DankMaterialShell until 2.0, patched (pkgs/dms-shell.nix); "dms" in names and commands is this. Its settings file is written by the shell itself, so it is seeded once
# from dms/settings.json and yours from then on; design tokens and the glass level keep updating their own keys.
{ config, lib, pkgs, yotpkgs, yotland-root, ... }:
let
  cfg = config.yotland;
  hyprctl = "${cfg.internal.stack.hyprland}/bin/hyprctl";
in
{
  config = lib.mkIf cfg.bar.enable {
    programs.dux-shell = { # its name since NixOS 26.11
      enable = true;
      package = yotpkgs.dms-shell;
      quickshell.package = yotpkgs.quickshell;
      systemd.enable = false; # hypr/hyprland.lua starts it, so it never runs inside another desktop
      plugins = {
        glassLevel.src = yotland-root + "/dms/plugins/glassLevel";
        dankHyprlandWindows.src = "${yotpkgs.dms-plugins}/DankHyprlandWindows";
      };
    };

    # The lock screen checks the password inside the shell, which has the held glibc; the modules in the system's own PAM
    # files are made for a newer one, do not load there, and then no password is ever right.
    # 900: before the text NixOS makes (1000, which would be joined to this one), after your own
    security.pam.services.dankshell.text = lib.mkOverride 900 ''
      auth required ${yotpkgs.linux-pam}/lib/security/pam_unix.so nullok
      account required ${yotpkgs.linux-pam}/lib/security/pam_unix.so
    '';

    services.power-profiles-daemon.enable = lib.mkDefault true;
    # dgop, khal, wtype: built into 2.x, separate programs for 1.6
    environment.systemPackages = [ yotpkgs.dgop pkgs.khal pkgs.wtype yotpkgs.yot-icons ]; # yot-icons: one size and corner for every app icon: yot-icons glass|colour|tint|off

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
        # an empty file is one the power went off on
        seed() { [ -s "$dms/$2" ] || run install -m644 "$1" "$dms/$2"; }
        seed ${yotland-root}/dms/settings.json settings.json
        seed ${pkgs.writeText "plugin_settings.json" (builtins.toJSON { glassLevel.enabled = true; dankHyprlandWindows.enabled = true; })} plugin_settings.json
        seed /dev/null .firstlaunch # no welcome window, no release notes
        seed /dev/null .changelog-${lib.versions.majorMinor yotpkgs.dms-shell.version}
      '';
      home.activation.yotlandIcons = lib.hm.dag.entryAfter [ "linkGeneration" "installPackages" ] ''
        XDG_DATA_DIRS="$newGenPath/home-path/share:/etc/profiles/per-user/${cfg.user}/share:/run/current-system/sw/share:/var/lib/flatpak/exports/share:$HOME/.local/share/flatpak/exports/share" \
          run ${lib.getExe yotpkgs.yot-icons} || true
      '';
    };
  };
}
