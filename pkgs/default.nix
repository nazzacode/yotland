# Every package Yotland builds. `held` = the nixpkgs Hyprland 0.56 comes from (flake.nix); compositor, plugins and shell must share it.
{ pkgs, held }:
let
  inherit (pkgs) lib;
  stack = u: rec {
    inherit (u) hyprland xdg-desktop-portal-hyprland;
    hyprglass = u.callPackage ./hyprglass.nix { };
    hypr-glass-tabs = u.callPackage ./hypr-glass-tabs.nix { };
  };
  patched = stack (held.extend (_: prev: {
    hyprland = prev.hyprland.overrideAttrs (o: {
      patches = (o.patches or [ ]) ++ [ ./patches/hyprland-lua-layout-resize.patch ];
    });
  }));
  script = name: runtimeInputs: text: pkgs.writeShellApplication { inherit name runtimeInputs text; };
  neowall = held.callPackage ./neowall.nix { };
  shader-cost = pkgs.writers.writePython3Bin "shader-cost" {
    libraries = with pkgs.python3Packages; [ moderngl glcontext ];
    flakeIgnore = [ "E501" "E731" "E401" "W503" "E302" "E305" ];
  } (builtins.readFile ../scripts/shader-cost.py);
in
patched // {
  stock = stack held; # the default: no patch, straight from the NixOS cache
  inherit neowall shader-cost;
  inherit (held) hyprlauncher mesa quickshell dgop;
  # renamed upstream in newer nixpkgs
  hyprland-qtutils = if (builtins.tryEval held.hyprland-qtutils.outPath).success then held.hyprland-qtutils else held.hyprland-guiutils;
  dms-shell = held.callPackage ./dms-shell.nix { };
  dms-plugins = held.callPackage ./dms-plugins.nix { };
  simple-icons = pkgs.callPackage ./simple-icons.nix { };
  yot-icons = pkgs.callPackage ./yot-icons.nix { };

  # hyprctl comes from the session's PATH, so these work with either Hyprland
  livewall = script "livewall"
    (with pkgs; [ mpvpaper neowall shader-cost libnotify glslviewer procps coreutils findutils gnugrep gawk ffmpeg util-linux systemd socat ])
    (builtins.readFile ../scripts/livewall.sh);

  wallpick = script "wallpick" [ ] ''
    dir=''${YOTLAND_DIR:-/etc/yotland/root}/wallpick
    qs ipc -p "$dir" call wallpick toggle 2>/dev/null || WALLPICK_OPEN=1 exec qs -p "$dir" -n -d
  '';

  hypr-rescue = script "hypr-rescue" (with pkgs; [ procps coreutils ]) (builtins.readFile ../scripts/hypr-rescue.sh);
  yot-config = script "yot-config" [ pkgs.coreutils held.lua5_5 ] (builtins.readFile ../scripts/yot-config.sh);
  ws-names-watch = script "ws-names-watch" [ pkgs.inotify-tools ] (builtins.readFile ../scripts/ws-names-watch.sh);
  hypr-shim = hyprland: script "hypr-shim" (with pkgs; [ coreutils gawk ]) ''
    REAL=${lib.getExe hyprland}
    RESCUE=${../hypr/rescue.lua}
    ${builtins.readFile ../scripts/hypr-shim.sh}
  '';
}
