# The smallest machine that runs Yotland. Copy it, then replace the boot and disk part with your hardware-configuration.nix.
{ pkgs, ... }:
{
  yotland = {
    enable = true;
    user = "you";
    host.keyboard = "us";
  };

  users.users.you = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" ];
    initialPassword = "changeme";
  };

  programs.firefox.enable = true;
  networking.hostName = "yotland";
  system.stateVersion = "26.11";

  # yours comes from `nixos-generate-config`
  boot.loader.systemd-boot.enable = true;
  fileSystems."/" = { device = "/dev/disk/by-label/nixos"; fsType = "ext4"; };
  fileSystems."/boot" = { device = "/dev/disk/by-label/boot"; fsType = "vfat"; };
}
