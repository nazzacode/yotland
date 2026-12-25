# The runtime tree: everything the desktop reads while running. Installed at /etc/yotland/root (or your checkout, yotland.liveDir).
{ lib }:
lib.fileset.toSource {
  root = ./.;
  fileset = lib.fileset.difference ./. ./default.nix;
}
