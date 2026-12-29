# Live ISO: the desktop, plus the installer. The live user is `nixos`, no password.
{ self }: { lib, pkgs, modulesPath, ... }:
let
  installer = pkgs.callPackage ../pkgs/yotland-install.nix { inherit self; };
  installed = more: (self.inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    modules = [ self.nixosModules.default ./installed.nix more ];
  }).config.system.build.toplevel;
  old = { # a computer without UEFI
    boot.loader.systemd-boot.enable = lib.mkForce false;
    boot.loader.efi.canTouchEfiVariables = lib.mkForce false;
    boot.loader.grub = { enable = true; device = "/dev/sda"; };
    fileSystems."/boot".enable = false;
  };
  # what the small files with your answers in them are made with
  tools = with pkgs; [
    ckbcomp libcap-text-verifier libxslt.bin lndir nukeReferences texinfo kmod.dev microcode-amd microcode-intel
    python3Packages.libxml2.bin python3Packages.libxml2.dev python3Packages.libxml2.py python3Packages.xmltodict
  ];
in
{
  imports = [ "${modulesPath}/installer/cd-dvd/installation-cd-minimal.nix" ./guest.nix ];
  yotland.user = "nixos";
  yotland.host.profile = "light";
  yotland.help.enable = true;
  services.getty.autologinUser = lib.mkForce null;
  networking.hostName = lib.mkForce "yotland";
  programs.firefox.enable = true;
  networking.wireless.enable = lib.mkForce false; # NetworkManager instead
  environment.systemPackages = [ installer pkgs.gparted ];

  # an install takes everything from the stick, so it needs no internet (the installer itself brings the sources)
  system.extraDependencies = [ (installed { }) (installed old) ] ++ tools;

  # how to go on from here, after the first hint about the keys has been drawn; a click starts the installer
  systemd.user.services.offer-install = {
    wantedBy = [ "yotland-session.target" ];
    after = [ "yotland-session.target" ];
    path = [ pkgs.libnotify pkgs.glib pkgs.gtk3 pkgs.coreutils "/run/current-system/sw" ];
    script = ''
      gdbus wait --session --timeout 900 org.freedesktop.Notifications; SECONDS=0
      until [ -e ~/.local/state/yotland/welcomed ] || [ $SECONDS -gt 30 ]; do sleep 1; done
      a=$(notify-send -a Yotland -t 0 -A default="Install" "Running from the stick" "Click here to install Yotland.")
      [ "$a" != default ] || exec ${lib.getExe pkgs.ghostty} -e /run/wrappers/bin/sudo yotland-install
    '';
  };

  isoImage.edition = lib.mkForce "yotland";
  image.baseName = lib.mkForce "yotland-x86_64-linux";
  isoImage.volumeID = "YOTLAND";
}
