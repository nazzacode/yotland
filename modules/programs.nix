# The programs that come with the desktop: this list, nothing hidden elsewhere. Yours instead: yotland.programs = with pkgs; [ … ];
# More beside it: environment.systemPackages. The browser, terminal and file manager that keys open: yotland.browser, .terminal.command, .files
{ config, lib, pkgs, yotpkgs, ... }:
let
  cfg = config.yotland;
  programs = with pkgs; [
    firefox # the web
    ghostty # terminal
    nautilus # Files
    gnome-text-editor
    loupe # pictures
    papers # PDFs
    yotpkgs.zathura # PDFs too, the page on glass
    mpv # video and music
    gnome-calculator
  ];
  opens = app: lib.flip lib.genAttrs (_: lib.mkDefault "${app}.desktop");
in
{
  options.yotland.programs = lib.mkOption {
    type = with lib.types; listOf package;
    default = programs;
    defaultText = lib.literalExpression "with pkgs; [ firefox ghostty nautilus gnome-text-editor loupe papers zathura mpv gnome-calculator ]";
    example = lib.literalExpression "with pkgs; [ firefox ghostty nautilus libreoffice ]";
    description = "The programs that come with the desktop. Setting it replaces the list; to add to it, use `environment.systemPackages`.";
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = cfg.programs;
    # what a file opens with, until you choose otherwise in Files. An entry for a program that is not here does nothing
    xdg.mime.defaultApplications = lib.mkMerge [
      (opens "org.gnome.Nautilus" [ "inode/directory" ])
      (opens "org.gnome.TextEditor" [ "text/plain" "application/x-zerosize" ])
      (opens "org.gnome.Papers" [ "application/pdf" ])
      (opens "org.gnome.Loupe" [ "image/jpeg" "image/png" "image/gif" "image/webp" "image/avif" "image/heic" "image/svg+xml" ])
      (opens "mpv" [ "video/mp4" "video/x-matroska" "video/webm" "video/quicktime" "audio/mpeg" "audio/flac" "audio/ogg" "audio/mp4" ])
    ];
  };
}
