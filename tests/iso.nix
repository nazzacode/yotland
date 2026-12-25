# Live ISO: the desktop, plus the stock NixOS install tools. The live user is `nixos`, no password.
{ lib, pkgs, modulesPath, ... }:
{
  imports = [ "${modulesPath}/installer/cd-dvd/installation-cd-minimal.nix" ./guest.nix ];
  yotland.user = "nixos";
  yotland.host.profile = "light";
  services.getty.autologinUser = lib.mkForce null;
  networking.hostName = lib.mkForce "yotland";
  programs.firefox.enable = true;
  networking.wireless.enable = lib.mkForce false; # NetworkManager instead
  environment.systemPackages = [
    (pkgs.writeShellApplication {
      name = "yotland-install";
      runtimeInputs = with pkgs; [ nixos-install-tools nix util-linux gnused ];
      text = builtins.readFile ../scripts/yotland-install.sh;
    })
    pkgs.gparted
  ];
  isoImage.edition = lib.mkForce "yotland";
  image.baseName = lib.mkForce "yotland-x86_64-linux";
  isoImage.volumeID = "YOTLAND";
}
