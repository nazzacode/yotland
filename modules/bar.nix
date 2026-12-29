# The shell: Dux 1.6.2, named DankMaterialShell until 2.0, patched (pkgs/dms-shell.nix); "dms" in names and commands is this. Its settings file is written by the shell itself, so it is seeded once
# from dms/settings.json and yours from then on; design tokens and the glass level keep updating their own keys.
{ config, lib, pkgs, yotpkgs, yotland-root, ... }:
let
  cfg = config.yotland;
  hyprctl = "${cfg.internal.stack.hyprland}/bin/hyprctl";
  pins = pkgs.writeText "session.json" (builtins.toJSON {
    pinnedApps = [ "org.gnome.Nautilus" ] ++ lib.optional (cfg.terminal.command == "ghostty") "com.mitchellh.ghostty"
      ++ lib.optionals cfg.webapps.enable (map (slug: "webapp-${slug}") (lib.attrNames cfg.webapps.apps));
  });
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
        yotlandMenu.src = yotland-root + "/dms/plugins/yotlandMenu"; # the mark in the bar: the system menu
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
    # who may open the lock screen. The shell is built from an older nixpkgs (flake.nix) and cannot load this system's modules:
    # without this file every password is wrong. The user's own file (Settings, Lock) goes before it
    environment.etc."pam.d/dankshell".text = lib.mkDefault ''
      auth required ${yotpkgs.linux-pam}/lib/security/pam_unix.so nullok
      account required ${yotpkgs.linux-pam}/lib/security/pam_unix.so
    '';
    environment.systemPackages = [ yotpkgs.dgop pkgs.khal pkgs.wtype yotpkgs.yot-logos ]; # yot-logos: every app's logo in one style (desktop/logos)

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

    # another wallpaper: the lock's picture, dark or light letters on the bar, the ground of the dock, and the glass solved for this picture
    systemd.user.paths.yotland-ink = {
      wantedBy = [ "default.target" ];
      pathConfig.PathChanged = "%h/.local/state/wallpick/current";
    };
    systemd.user.services.yotland-ink = {
      wantedBy = [ "default.target" ];
      path = [ pkgs.ffmpeg-headless pkgs.python3 cfg.internal.stack.hyprland yotpkgs.dms-shell ];
      serviceConfig = { Type = "oneshot"; Nice = 10; };
      script = ''
        [ -s "$HOME/.local/state/wallpick/current" ] || exit 0
        python3 /etc/yotland/root/bin/lock-picture || true # the still behind the lock screen, and its letters
        python3 /etc/yotland/root/bin/bar-ink && python3 /etc/yotland/root/bin/glass-level follow
      '';
    };

    # an app arrives between rebuilds (Flatpak) → draw what is missing (only that: about a second)
    systemd.user.paths.yotland-logos = {
      wantedBy = [ "default.target" ];
      pathConfig.PathChanged = [ "%h/.local/share/applications" "%h/.local/share/flatpak/exports/share/applications" "/var/lib/flatpak/exports/share/applications" ];
    };
    systemd.user.services.yotland-logos = {
      environment.XDG_DATA_DIRS = "/etc/profiles/per-user/${cfg.user}/share:/run/current-system/sw/share:/var/lib/flatpak/exports/share:%h/.local/share/flatpak/exports/share";
      serviceConfig = { Type = "oneshot"; Nice = 10; };
      script = "sleep 3; exec ${lib.getExe yotpkgs.yot-logos}"; # let the installer finish
    };

    home-manager.users.${cfg.user} = { lib, config, ... }: {
      home.activation.yotlandBar = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        dms=${config.xdg.configHome}/DankMaterialShell
        run mkdir -p "$dms"
        # an empty file is one the power went off on
        seed() { [ -s "$dms/$2" ] || run install -m644 "$1" "$dms/$2"; }
        seed ${yotland-root}/dms/settings.json settings.json
        seed ${pkgs.writeText "plugin_settings.json" (builtins.toJSON { glassLevel.enabled = true; yotlandMenu.enabled = true; dankHyprlandWindows.enabled = true; })} plugin_settings.json
        # the dock starts with files, a terminal and your web apps; right-click an icon to pin or unpin
        [ -e ${config.xdg.stateHome}/DankMaterialShell/session.json ] || run install -Dm644 ${pins} ${config.xdg.stateHome}/DankMaterialShell/session.json
        seed /dev/null .firstlaunch # no welcome window, no release notes
        seed /dev/null .changelog-${lib.versions.majorMinor yotpkgs.dms-shell.version}
      '';
      home.activation.yotlandLogos = lib.hm.dag.entryAfter [ "linkGeneration" "installPackages" ] ''
        XDG_DATA_DIRS="$newGenPath/home-path/share:/etc/profiles/per-user/${cfg.user}/share:/run/current-system/sw/share:/var/lib/flatpak/exports/share:$HOME/.local/share/flatpak/exports/share" \
          run ${lib.getExe yotpkgs.yot-logos} || true
      '';
    };
  };
}
