# yotland-help: get online, find out what is wrong, ask Claude, let a friend in. Off unless you ask; the USB stick has it on.
{ config, lib, pkgs, ... }:
let
  cfg = config.yotland;
  tool = pkgs.writeShellApplication {
    name = "yotland-help";
    runtimeInputs = with pkgs; [ networkmanager tailscale curl git pciutils usbutils iw util-linux gnugrep gnused coreutils claude-code ];
    inheritPath = true; # sudo, nixos-rebuild
    text = builtins.readFile ../scripts/yotland-help.sh;
  };
  item = pkgs.makeDesktopItem {
    name = "yotland-help";
    desktopName = "Help and repair";
    comment = "Get online, make a report, ask Claude, let a friend in";
    exec = "${lib.getExe pkgs.ghostty} -e ${lib.getExe tool}";
    icon = "help-browser";
    categories = [ "System" ];
    keywords = [ "wifi" "internet" "claude" "repair" "update" ];
  };
in
{
  config = lib.mkIf cfg.help.enable {
    environment.systemPackages = [ tool item ] ++ (with pkgs; [ claude-code git gh pciutils usbutils iw ethtool dnsutils libimobiledevice ]);
    nixpkgs.config.allowUnfreePredicate = p: lib.elem (lib.getName p) [ "claude-code" "b43-firmware" "broadcom-bt-firmware" ];

    # a program died: say so once a day, and offer to have Claude look into it. Nothing leaves this computer before you press
    systemd.user.services.yotland-mend = {
      wantedBy = [ "default.target" ];
      environment.PATH = lib.mkForce "/run/current-system/sw/bin:/etc/profiles/per-user/%u/bin";
      serviceConfig = { ExecStart = "${pkgs.python3}/bin/python3 -B /etc/yotland/root/bin/yot-mend watch"; Restart = "always"; RestartSec = 10; MemoryMax = "60M"; };
    };

    # older Broadcom chips; the firmware for the others is in linux-firmware
    hardware.enableRedistributableFirmware = lib.mkDefault true;
    hardware.firmware = with pkgs; [ b43Firmware_5_1_138 b43Firmware_6_30_163_46 broadcom-bt-firmware ];
    networking.networkmanager.enable = lib.mkDefault true;
    services.usbmuxd.enable = true; # an iPhone on a cable shares its internet; Android needs nothing

    # A friend gets in only after `yotland-help let-in`: with a key, and through Tailscale. The open network sees no ssh.
    services.tailscale.enable = true;
    services.openssh = {
      enable = true;
      openFirewall = lib.mkDefault false;
      settings = { PasswordAuthentication = lib.mkDefault false; KbdInteractiveAuthentication = lib.mkDefault false; };
    };
    networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 22 ];
  };
}
