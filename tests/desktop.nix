# Boots a machine with Yotland, logs in, and checks that the session is really there. Screenshots land in the result.
{ pkgs, self }:
pkgs.testers.runNixOSTest {
  name = "yotland-desktop";
  skipTypeCheck = true;
  nodes.machine = { lib, ... }: {
    imports = [ self.nixosModules.default ./guest.nix ];
    users.users.yotland = { isNormalUser = true; uid = 1000; extraGroups = [ "wheel" "networkmanager" ]; password = "yotland"; };
    virtualisation = {
      memorySize = 4096;
      cores = 4;
      qemu.options = [ "-vga none" "-device virtio-gpu-pci,xres=1920,yres=1080" ];
    };
  };
  testScript = builtins.readFile ./desktop.py;
}
