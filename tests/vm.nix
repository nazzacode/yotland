# nix run .#vm · boots into the desktop. Software rendering, so no blur; see docs/install.md for a GPU-backed window.
{ modulesPath, ... }:
{
  imports = [ "${modulesPath}/virtualisation/qemu-vm.nix" ./guest.nix ];
  users.users.yotland = { isNormalUser = true; extraGroups = [ "wheel" "networkmanager" ]; password = "yotland"; };
  networking.hostName = "yotland";
  programs.firefox.enable = true;
  virtualisation = {
    memorySize = 4096;
    cores = 4;
    diskSize = 8192;
    resolution = { x = 1920; y = 1080; };
    qemu.options = [ "-vga none" "-device virtio-gpu-pci,xres=1920,yres=1080" ];
  };
}
