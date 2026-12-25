# The runtime tree: everything the desktop reads while running. Installed at /etc/yotland/root (or your checkout, yotland.liveDir).
{ lib }:
lib.fileset.toSource {
  root = ./.;
  fileset = lib.fileset.unions [ ./bin ./design ./dms ./ghostty ./hypr ./leader ./shaders ./wallpick ];
}
