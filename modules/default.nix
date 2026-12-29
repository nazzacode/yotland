# yotland.*: one switch, or one per part. Every part's `enable` follows yotland.enable unless you set it.
{ yotpkgs, root, version, tabstack }:
{ lib, ... }:
{
  _module.args = { inherit yotpkgs; yotland-root = root; yotland-version = version; inherit tabstack; };
  imports = [
    ./options.nix ./base.nix ./session.nix ./bar.nix ./glass.nix ./leader.nix
    ./wallpaper.nix ./rescue.nix ./terminal.nix ./webapps.nix ./zen.nix ./extras.nix ./login.nix ./help.nix
  ];
}
