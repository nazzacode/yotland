# yotland.*: one switch, or one per part. Every part's `enable` follows yotland.enable unless you set it.
{ yotpkgs, root, version }:
{ lib, ... }:
{
  _module.args = { inherit yotpkgs; yotland-root = root; yotland-version = version; };
  imports = [
    ./options.nix ./base.nix ./session.nix ./bar.nix ./glass.nix ./leader.nix
    ./wallpaper.nix ./rescue.nix ./terminal.nix ./webapps.nix ./zen.nix ./extras.nix ./login.nix ./help.nix ./updates.nix ./files.nix ./programs.nix
  ];
}
