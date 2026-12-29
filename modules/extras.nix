# Off until you ask for them: your calendars and tasks on the desktop and answers in the search (both ask a service, with your key), dictation
{ config, lib, pkgs, ... }:
let
  cfg = config.yotland;
  on = lib.optional cfg.todo.enable "todo" ++ lib.optional (cfg.ask.model != null) "ask" ++ lib.optional cfg.dictation.enable "dictation";
  bin = "/etc/yotland/root/bin";
in
{
  config = lib.mkMerge [
    (lib.mkIf (on != [ ]) { environment.etc."yotland/extras".text = lib.concatStringsSep " " on + "\n"; }) # what the shells look at
    (lib.mkIf cfg.bar.enable { # calendars for the panel behind Super+[: `yot-calendar add` asks for a private address (iCal). Without one nothing runs
      environment.systemPackages = [ (pkgs.writeShellScriptBin "yot-calendar" ''exec ${pkgs.python3}/bin/python3 -B ${bin}/yot-calendar "$@"'') ];
      systemd.user.timers.yotland-calendar = {
        wantedBy = [ "timers.target" ];
        unitConfig.ConditionPathExists = "%h/.config/yotland/calendars";
        timerConfig = { OnStartupSec = "1min"; OnUnitActiveSec = "15min"; };
      };
      systemd.user.services.yotland-calendar = {
        unitConfig.ConditionPathExists = "%h/.config/yotland/calendars";
        path = [ pkgs.python3 ];
        serviceConfig = { Type = "oneshot"; Nice = 10; };
        script = "exec python3 -B ${bin}/yot-calendar";
      };
    })
    (lib.mkIf (cfg.ask.model != null) { environment.etc."yotland/ask-model".text = cfg.ask.model + "\n"; })
    (lib.mkIf cfg.todo.enable {
      environment.systemPackages = [
        (pkgs.writeShellScriptBin "yot-todo" ''exec python3 -B ${bin}/yot-todo "$@"'')
        (pkgs.makeDesktopItem {
          name = "yotland-todo"; desktopName = "To-dos: hide or show"; genericName = "Widget on the desktop"; comment = "The list on the empty desktop";
          exec = "${bin}/yot-widgets toggle todo"; icon = "/etc/yotland/root/design/knot.svg"; categories = [ "Utility" ]; keywords = [ "widget" "tasks" "todo" "linear" ];
        })
      ];
      # what = Linear, every five minutes and as soon as the key is there; where = measured on each new wallpaper
      systemd.user.timers.yotland-todo = {
        wantedBy = [ "timers.target" ];
        timerConfig = { OnStartupSec = "20s"; OnUnitActiveSec = "5min"; };
      };
      systemd.user.paths.yotland-todo = {
        wantedBy = [ "default.target" ];
        pathConfig.PathChanged = "%h/.config/yotland/linear.key";
      };
      systemd.user.services.yotland-todo = {
        path = [ pkgs.python3 ];
        serviceConfig = { Type = "oneshot"; Nice = 10; };
        script = "exec python3 -B ${bin}/yot-todo";
      };
      systemd.user.paths.yotland-todo-place = {
        wantedBy = [ "default.target" ];
        pathConfig.PathChanged = [ "%h/.local/state/wallpick/current" "%h/.local/state/yotland/todo-box" ];
      };
      systemd.user.services.yotland-todo-place = {
        path = [ pkgs.python3 pkgs.ffmpeg-headless ];
        serviceConfig = { Type = "oneshot"; Nice = 10; };
        script = "exec python3 -B ${bin}/yot-todo place";
      };
    })
    (lib.mkIf cfg.dictation.enable {
      environment.systemPackages = [ pkgs.voxtype ];
      environment.etc."yotland/dictation-model".text = cfg.dictation.model + "\n";
      environment.etc."yotland/voxtype.toml".source = (pkgs.formats.toml { }).generate "voxtype.toml" {
        hotkey.enabled = false; # Super+S, bin/dictate
        audio = { device = "default"; sample_rate = 16000; max_duration_secs = 300; feedback = { enabled = true; theme = "subtle"; volume = 0.5; }; };
        whisper = { inherit (cfg.dictation) model; language = if lib.hasSuffix ".en" cfg.dictation.model then "en" else "auto"; };
        output = { mode = "type"; fallback_to_clipboard = true; notification = { on_recording_start = false; on_recording_stop = false; on_transcription = false; }; };
        osd.enabled = false;
      };
      # started by bin/dictate on first use. Your own ~/.config/voxtype/config.toml wins
      systemd.user.services.yotland-dictation = {
        partOf = [ "yotland-session.target" ];
        path = [ pkgs.voxtype pkgs.libnotify ];
        script = ''
          own=''${XDG_CONFIG_HOME:-$HOME/.config}/voxtype/config.toml
          [ -e "$own" ] || own=/etc/yotland/voxtype.toml
          exec voxtype -q -c "$own" --no-hotkey daemon # -q: without it every sentence lands in the journal
        '';
        serviceConfig.Restart = "on-failure";
      };
    })
  ];
}
