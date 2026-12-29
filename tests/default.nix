{ pkgs, self }:
let
  inherit (pkgs) lib;
  parts = [ "layout" "glass" "bar" "leader" "wallpaper" "rescue" "terminal" "webapps" ];
  boots = import ./boots.nix { inherit pkgs self; };
  run = name: inputs: text: pkgs.runCommand name { nativeBuildInputs = inputs; } "cd ${self}\n${text}\ntouch $out";
in
{
  # config syntax + unit test of the last-good loader (Tabstack tests its layout and drawers itself)
  lua = run "yotland-lua" [ pkgs.lua5_5 ] ''
    cd desktop; for f in hypr/*.lua leader/*.lua; do luac -p -o /dev/null "$f"; done
    cd hypr; for t in tests/*_test.lua; do lua "$t" .; done
  '';
  # no personal strings (tests/scrub-check.sh needs a git tree, so make one)
  scrub = pkgs.runCommand "yotland-scrub" { nativeBuildInputs = [ pkgs.git ]; } ''
    cp -r ${self} src && chmod -R u+w src && cd src && git init -q && git add -A
    bash tests/scrub-check.sh && touch $out
  '';
  docs = pkgs.runCommand "yotland-docs" { } ''
    diff -ru ${self}/docs/generated ${self.packages.${pkgs.stdenv.hostPlatform.system}.docs} || { echo "run: nix run .#docs-update" >&2; exit 1; }
    touch $out
  '';
  # the questions and the files, without a disk; installer-disk is the rest
  installer = pkgs.runCommand "yotland-installer" { nativeBuildInputs = [ pkgs.nix pkgs.gawk ]; } ''
    export YOTLAND_TARGET=$PWD/mnt YOTLAND_LAYOUTS=${pkgs.xkeyboard_config}/share/X11/xkb/rules/base.lst YOTLAND_ZONES=${pkgs.tzdata}/share/zoneinfo
    mkdir mnt
    # "uk" fits two layouts, so it asks again; so does a user name that is not one
    printf '%s\n' uk gb london 'Ada L' root Ada box | bash ${self}/scripts/yotland-install.sh --dry
    for want in 'user = "ada"' 'keyboard = "gb"' '"Europe/London"' 'hostName = "box"'; do grep -q "$want" mnt/etc/nixos/configuration.nix; done
    for f in mnt/etc/nixos/*.nix; do nix-instantiate --parse "$f" --store dummy:// >/dev/null; done
    touch $out
  '';
  installer-disk = import ./installer-disk.nix { inherit pkgs; };
  example = self.nixosConfigurations.example.config.system.build.toplevel;
  # the configurations the docs print
  boots-example = boots "example" { imports = [ ../docs/examples/minimal/configuration.nix ]; };
  boots-no-bar = boots "no-bar" { yotland.bar.enable = false; yotland.wallpaper.enable = false; };
  boots-layout-only = boots "layout-only" { yotland = lib.genAttrs [ "bar" "glass" "leader" "wallpaper" "webapps" ] (_: { enable = false; }); };
  # a part without the session does nothing, and says so
  warning = let w = (self.nixosConfigurations.example.extendModules { modules = [{ yotland = { enable = lib.mkForce false; layout.enable = true; }; }]; }).config.warnings;
    in assert lib.any (lib.hasPrefix "yotland: these parts run only inside") w; pkgs.emptyFile;
  desktop = import ./desktop.nix { inherit pkgs self; };
}
// lib.mapAttrs' (part: _: {
  # one part and nothing else must boot to a desktop you can use
  name = "part-${part}";
  value = boots "part-${part}" { yotland = lib.genAttrs parts (p: { enable = lib.mkForce (p == part); }); };
}) (lib.genAttrs parts (_: 1))
