# Shared by the VM, the ISO and the tests: a throwaway user who is logged straight in.
{ lib, ... }:
{
  yotland = {
    enable = true;
    user = lib.mkDefault "yotland";
    host.profile = lib.mkDefault "software";
    login.autoLogin = true;
  };
  security.sudo.wheelNeedsPassword = false;
  system.stateVersion = "26.11";
}
