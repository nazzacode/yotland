# What the installer writes, for a computer nobody has: its programs travel on the ISO, so that an install copies them from there.
{ config, modulesPath, ... }:
{
  imports = [ "${modulesPath}/installer/scan/not-detected.nix" ];
  yotland = { enable = true; user = "you"; host.profile = "light"; help.enable = true; };
  users.users.you = { isNormalUser = true; extraGroups = [ "wheel" "networkmanager" ]; };
  programs.firefox.enable = true;
  networking.hostName = "yotland";
  boot.loader.systemd-boot = { enable = true; configurationLimit = 10; };
  boot.loader.efi.canTouchEfiVariables = true;
  zramSwap.enable = true;
  hardware.cpu.intel.updateMicrocode = true;
  hardware.cpu.amd.updateMicrocode = true;
  fileSystems."/" = { device = "/dev/disk/by-label/yotland"; fsType = "ext4"; };
  fileSystems."/boot" = { device = "/dev/disk/by-label/YOTSTART"; fsType = "vfat"; };
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  system.stateVersion = "26.11";
}
