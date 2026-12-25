# boots <name> <module>: does this configuration reach a desktop a newcomer can use? Something is on the screen before any
# key is pressed, Super+Enter opens a terminal, Super+D a launcher, and with the leader part Super+/ the key sheet.
{ pkgs, self }: name: module:
pkgs.testers.runNixOSTest ({ config, ... }: {
  name = "yotland-${name}";
  skipTypeCheck = true;
  nodes.machine = { lib, config, ... }: {
    imports = [ self.nixosModules.default ./guest.nix module ];
    users.users.${config.yotland.user} = { isNormalUser = true; uid = 1000; password = lib.mkIf (name != "example") "yotland"; };
    virtualisation = {
      memorySize = 3072;
      cores = 4;
      qemu.options = [ "-vga none" "-device virtio-gpu-pci,xres=1920,yres=1080" ];
    };
  };
  testScript = let y = config.nodes.machine.yotland; in ''
    USER, BAR, LEADER = "${y.user}", ${if y.bar.enable then "True" else "False"}, ${if y.leader.enable then "True" else "False"}
  '' + builtins.readFile ./boots.py;
})
