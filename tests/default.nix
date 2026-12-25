{ pkgs, self }:
let
  inherit (pkgs) lib;
  run = name: inputs: text: pkgs.runCommand name { nativeBuildInputs = inputs; } "cd ${self}\n${text}\ntouch $out";
in
{
  # config syntax + unit test of the last-good loader (Colonnade tests its layout and drawers itself)
  lua = run "yotland-lua" [ pkgs.lua5_5 ] ''
    for f in hypr/*.lua leader/*.lua; do luac -p -o /dev/null "$f"; done
    cd hypr; for t in tests/*_test.lua; do lua "$t" .; done
  '';
  # no personal strings (release/scrub-check.sh needs a git tree, so make one)
  scrub = pkgs.runCommand "yotland-scrub" { nativeBuildInputs = [ pkgs.git ]; } ''
    cp -r ${self} src && chmod -R u+w src && cd src && git init -q && git add -A
    bash release/scrub-check.sh && touch $out
  '';
  docs = pkgs.runCommand "yotland-docs" { } ''
    diff -ru ${self}/docs/generated ${self.packages.${pkgs.stdenv.hostPlatform.system}.docs} || { echo "run: nix run .#docs-update" >&2; exit 1; }
    touch $out
  '';
  installer = pkgs.runCommand "yotland-installer" { nativeBuildInputs = [ pkgs.nix ]; } ''
    export YOTLAND_TARGET=$PWD/mnt; mkdir mnt
    printf 'ada\nbox\ngb\nlight\n/dev/vda\n' | bash ${self}/scripts/yotland-install.sh --dry
    grep -q 'user = "ada"' mnt/etc/nixos/configuration.nix
    for f in mnt/etc/nixos/*.nix; do nix-instantiate --parse "$f" --store dummy:// >/dev/null; done
    touch $out
  '';
  example = self.nixosConfigurations.example.config.system.build.toplevel;
  desktop = import ./desktop.nix { inherit pkgs self; };
}
// lib.mapAttrs' (part: _: {
  # every part must evaluate and build on its own
  name = "part-${part}";
  value = (self.nixosConfigurations.example.extendModules {
    modules = [{ yotland = { enable = lib.mkForce false; ${part}.enable = true; }; }];
  }).config.system.build.etc;
}) { layout = 1; glass = 1; bar = 1; leader = 1; wallpaper = 1; rescue = 1; terminal = 1; webapps = 1; }
