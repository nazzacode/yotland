# Hyprland itself, the services a bare NixOS lacks, and the config link.
{ config, lib, pkgs, yotpkgs, ... }:
let
  cfg = config.yotland;
  inherit (cfg.internal) stack;
  inherit (cfg.host) keyboard keyboardOptions;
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
    # Drivers are loaded into Hyprland itself, so they must not be newer than its C library: 26.11's Mesa wants glibc 2.43,
    # the held Hyprland has 2.42 and would find no driver. The other way round is fine, so every app can use these.
    hardware.graphics.package = lib.mkOverride 900 yotpkgs.mesa; # above the NixOS default, below yours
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
    # the login screen and the text consoles have the keys of the desktop, or a password typed here is wrong there
    services.xserver.xkb.layout = lib.mkDefault keyboard;
    console.keyMap = lib.mkIf (keyboard != "us") (lib.mkDefault (pkgs.runCommand "yotland-keymap" { } ''
      ${lib.getExe' pkgs.ckbcomp "ckbcomp"} -layout ${lib.escapeShellArg keyboard} -option ${lib.escapeShellArg keyboardOptions} > $out
    ''));
    programs.dconf = {
      enable = true;
      # the shell starts dark; without this, apps that ask the system start light until the first switch
      profiles.user.databases = [{ settings."org/gnome/desktop/interface".color-scheme = "prefer-dark"; }];
    };

    # started by hypr/hyprland.lua once the compositor is up; brings graphical-session.target, which the portal requires
    systemd.user.targets.yotland-session = {
      description = "Yotland session";
      bindsTo = [ "graphical-session.target" ];
      wants = [ "graphical-session-pre.target" ];
      after = [ "graphical-session-pre.target" ];
    };

    fonts.fontconfig.enable = true; # the installer image turns it off
    # the interface fonts `design font` offers, and lucide: every icon of the shell and the menu
    fonts.packages = with pkgs; [ (google-fonts.override { fonts = [ "RadioCanada" "HankenGrotesk" "InstrumentSans" "SchibstedGrotesk" "GolosText" "AtkinsonHyperlegibleNext" "Onest" ]; }) inter lucide nerd-fonts.jetbrains-mono dejavu_fonts noto-fonts-color-emoji ];

    # without a schema on the path, gsettings fails and the shell cannot tell apps about dark and light
    environment.sessionVariables.GSETTINGS_SCHEMA_DIR = lib.mkDefault (pkgs.glib.getSchemaPath pkgs.gsettings-desktop-schemas);

    environment.systemPackages = (with pkgs; [
      nautilus btop playerctl brightnessctl grim slurp wl-clipboard
      glib gsettings-desktop-schemas gtk3 # gsettings (dark/light), gtk-launch
      xrdb adwaita-icon-theme
    ]) ++ [ yotpkgs.yot-config yotpkgs.ws-names-watch ]
      ++ lib.optional (!cfg.bar.enable) pkgs.fuzzel # Super+D without the shell's launcher
      ++ lib.optional (cfg.terminal.command == "ghostty") pkgs.ghostty; # Super+Return works with the terminal part off too

    home-manager.users.${cfg.user} = { config, ... }: {
      xdg.configFile."hypr/hyprland.lua".source = config.lib.file.mkOutOfStoreSymlink "/etc/yotland/root/hypr/init.lua";
      home.pointerCursor = {
        enable = lib.mkDefault true;
        package = lib.mkDefault pkgs.adwaita-icon-theme;
        name = lib.mkDefault "Adwaita";
        size = lib.mkDefault 24;
        gtk.enable = lib.mkDefault true;
      };
    };
  };
}
