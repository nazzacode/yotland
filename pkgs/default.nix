# Every package Yotland builds. `held` = the nixpkgs Hyprland 0.56 comes from (flake.nix); compositor, plugins and shell must share it.
{ pkgs, held, wallpick }:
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
in
patched // {
  stock = stack held; # the default: no patch, straight from the NixOS cache
  inherit neowall;
  inherit (held) mesa quickshell dgop linux-pam;
  # renamed upstream in newer nixpkgs
  hyprland-qtutils = if (builtins.tryEval held.hyprland-qtutils.outPath).success then held.hyprland-qtutils else held.hyprland-guiutils;
  dms-shell = held.callPackage ./dms-shell.nix { };
  dms-plugins = held.callPackage ./dms-plugins.nix { };
  simple-icons = pkgs.callPackage ./simple-icons.nix { };
  # on the bottom layer, above the wallpaper the shell draws itself; `layer` in ~/.config/wallpick/config still wins
  # our own picker (desktop/wallpick) on its program; Backdrop.qml, which draws the stills, stays
  wallpick = (pkgs.callPackage "${wallpick}/package.nix" { inherit (held) quickshell; inherit neowall; }).overrideAttrs {
    patches = [ ./patches/wallpick-fav.patch ./patches/wallpick-groups.patch ];
    postPatch = ''
      substituteInPlace bin/wallpick --replace-fail '[layer]=background' '[layer]=bottom'
      find shell -name '*.qml' ! -name Backdrop.qml -delete
      cp ${../desktop/wallpick}/*.qml shell/
      cp ${../desktop/wallpick/shaders}/* shaders/
    '';
  };
  zathura = pkgs.callPackage ./zathura.nix { };
  yot-logos = pkgs.callPackage ./yot-logos.nix { };

  # hyprctl comes from the session's PATH, so these work with either Hyprland
  hypr-rescue = script "hypr-rescue" (with pkgs; [ procps coreutils ]) (builtins.readFile ../scripts/hypr-rescue.sh);
  yot-config = script "yot-config" [ pkgs.coreutils held.lua5_5 ] (builtins.readFile ../scripts/yot-config.sh);
  ws-names-watch = script "ws-names-watch" [ pkgs.inotify-tools ] (builtins.readFile ../scripts/ws-names-watch.sh);
  hypr-shim = hyprland: script "hypr-shim" (with pkgs; [ coreutils gawk ]) ''
    REAL=${lib.getExe hyprland}
    RESCUE=${../desktop/hypr/rescue.lua}
    ${builtins.readFile ../scripts/hypr-shim.sh}
  '';
}
