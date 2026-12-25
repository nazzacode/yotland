# Hyprland itself, the services a bare NixOS lacks, and the config link.
{ config, lib, pkgs, yotpkgs, ... }:
let
  cfg = config.yotland;
  inherit (cfg.internal) stack;
in
{
  config = lib.mkIf cfg.enable {
    programs.hyprland = {
      enable = true;
      package = stack.hyprland;
      portalPackage = stack.xdg-desktop-portal-hyprland; # must match the compositor
    };
    xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];

    hardware.graphics.enable = lib.mkDefault true;
    hardware.bluetooth.enable = lib.mkDefault true;
    networking.networkmanager.enable = lib.mkDefault true;
    security.polkit.enable = true;
    security.rtkit.enable = lib.mkDefault true;
    services = {
      pipewire = { enable = lib.mkDefault true; pulse.enable = lib.mkDefault true; alsa.enable = lib.mkDefault true; };
      gnome.gnome-keyring.enable = lib.mkDefault true;
      gvfs.enable = lib.mkDefault true; # trash, network shares in the file manager
      upower.enable = lib.mkDefault true;
    };
    programs.dconf = {
      enable = true;
      # the shell starts dark; without this, apps that ask the system start light until the first switch
      profiles.user.databases = [{ settings."org/gnome/desktop/interface".color-scheme = "prefer-dark"; }];
    };

    fonts.fontconfig.enable = true; # the installer image turns it off
    fonts.packages = with pkgs; [ inter nerd-fonts.jetbrains-mono dejavu_fonts noto-fonts-color-emoji ];

    # without a schema on the path, gsettings fails and the shell cannot tell apps about dark and light
    environment.sessionVariables.GSETTINGS_SCHEMA_DIR = lib.mkDefault (pkgs.glib.getSchemaPath pkgs.gsettings-desktop-schemas);

    environment.systemPackages = (with pkgs; [
      nautilus btop playerctl brightnessctl grim slurp wl-clipboard
      glib gsettings-desktop-schemas gtk3 # gsettings (dark/light), gtk-launch
      xrdb adwaita-icon-theme
    ]) ++ [ yotpkgs.yot-config yotpkgs.ws-names-watch ];

    home-manager.users.${cfg.user} = { config, ... }: {
      xdg.configFile."hypr/hyprland.lua".source = config.lib.file.mkOutOfStoreSymlink "/etc/yotland/root/hypr/init.lua";
      home.pointerCursor = {
        package = lib.mkDefault pkgs.adwaita-icon-theme;
        name = lib.mkDefault "Adwaita";
        size = lib.mkDefault 24;
        gtk.enable = lib.mkDefault true;
      };
    };
  };
}
