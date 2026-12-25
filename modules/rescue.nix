# Staying up: crash → your own config again, not safe mode; keys that work while Hyprland hangs; a runaway-log guard.
{ config, lib, pkgs, yotpkgs, ... }:
let
  cfg = config.yotland;
  inherit (cfg.internal) stack home;
  shim = yotpkgs.hypr-shim stack.hyprland;
  hyprctl = "${stack.hyprland}/bin/hyprctl";
  # same file name as the stock entry and listed first, so this one is used
  session = (pkgs.writeTextDir "share/wayland-sessions/hyprland.desktop" ''
    [Desktop Entry]
    Name=Yotland
    Comment=Hyprland with the Yotland config
    Exec=${stack.hyprland}/bin/start-hyprland --path ${lib.getExe shim}
    Type=Application
    DesktopNames=Hyprland
  '').overrideAttrs { passthru.providedSessions = [ "hyprland" ]; };
  dialog = lib.hiPrio (pkgs.writeShellScriptBin "hyprland-dialog" ''
    # the safe-mode box names no keys; add them
    a=("$@")
    case "$*" in *"Safe Mode"* | *"safe mode"*)
      for i in "''${!a[@]}"; do [ "''${a[$i]}" = --text ] && a[i+1]+="<br><br><b>Keys here:</b> Super+Q terminal · Super+R launcher · Super+E files · Super+C close · Super+M log out"; done ;;
    esac
    exec ${yotpkgs.hyprland-qtutils}/bin/hyprland-dialog "''${a[@]}"
  '');
in
{
  config = lib.mkIf cfg.rescue.enable {
    services.displayManager.sessionPackages = lib.mkBefore [ session ];

    environment.systemPackages = [
      yotpkgs.hypr-rescue yotpkgs.hyprland-qtutils pkgs.fuzzel dialog
      # Hyprland's safe mode calls these three by name; its own launcher quits without a GPU
      (pkgs.writeShellScriptBin "hyprlauncher" "exec fuzzel")
      (pkgs.writeShellScriptBin "kitty" ''exec ${cfg.terminal.command} "$@"'')
      (pkgs.writeShellScriptBin "dolphin" ''exec ${cfg.files} "$@"'')
    ];

    # sync, remount read-only, kill, reboot, keyboard; no debug dumps
    boot.kernel.sysctl."kernel.sysrq" = lib.mkDefault 244;

    # actkbd reads the keyboard outside Hyprland and only listens. 29/97 Ctrl, 56/100 Alt, 42 Shift, 14 Backspace, 60/61 F2/F3
    services.actkbd = {
      enable = true;
      bindings =
        let
          rescue = "${pkgs.util-linux}/bin/runuser -u ${cfg.user} -- env HOME=${home} ${lib.getExe yotpkgs.hypr-rescue}";
          reboot = "/bin/sh -c 'echo s > /proc/sysrq-trigger; sleep 2; echo u > /proc/sysrq-trigger; sleep 1; echo b > /proc/sysrq-trigger'";
          chords = keys: lib.concatMap (c: map (a: [ c a ] ++ keys) [ 56 100 ]) [ 29 97 ];
          bind = command: keys: map (k: { keys = k; events = [ "key" ]; inherit command; }) (chords keys);
        in
        bind rescue [ 14 ]                       # Ctrl+Alt+Backspace: end Hyprland, keep a report
        ++ bind reboot [ 42 14 ]                 # Ctrl+Alt+Shift+Backspace: sync, reboot
        ++ bind "${pkgs.kbd}/bin/chvt 3" [ 61 ]  # Ctrl+Alt+F3: text console
        ++ bind "${pkgs.kbd}/bin/chvt 2" [ 60 ]; # Ctrl+Alt+F2: back
    };

    # A shell stuck in an error loop can fill $XDG_RUNTIME_DIR with its log and take the bar down with it.
    # Every minute: truncate any log over 256 MB; if it was the bar's, stop the bar: hypr/hyprland.lua starts it again.
    systemd.user.timers.yotland-log-guard = {
      wantedBy = [ "timers.target" ];
      timerConfig = { OnBootSec = "1min"; OnUnitActiveSec = "1min"; };
    };
    systemd.user.services.yotland-log-guard = {
      serviceConfig.Type = "oneshot";
      path = with pkgs; [ coreutils findutils gnugrep ];
      script = ''
        restart=
        for f in $(find "$XDG_RUNTIME_DIR/quickshell/by-id" -name 'log.*' -size +256M 2>/dev/null); do
          grep -qs -m1 danklinux-shell "$(dirname "$f")/log.log" && restart=1 # line 1 names the config
          truncate -s 0 "$f"
        done
        [ -n "$restart" ] || exit 0
        for s in "$XDG_RUNTIME_DIR"/hypr/*/.socket.sock; do
          [ -S "$s" ] && ${hyprctl} -i "$(basename "$(dirname "$s")")" dispatch \
            "hl.dsp.exec_cmd('dms kill')" && break
        done
      '';
    };
  };
}
