{ pkgs, self }:
let
  inherit (pkgs) lib;
  parts = [ "layout" "glass" "bar" "leader" "wallpaper" "rescue" "terminal" "webapps" ];
  boots = import ./boots.nix { inherit pkgs self; };
  run = name: inputs: text: pkgs.runCommand name { nativeBuildInputs = inputs; } "cd ${self}\n${text}\ntouch $out";
in
{
  # config syntax, the last-good loader, the layout and the scratch layer, every part of the keys that can be tried without a screen
  lua = run "yotland-lua" [ pkgs.lua5_5 ] ''
    cd desktop; for f in hypr/*.lua tabstack/*.lua leader/*.lua arpeggio/*.lua; do luac -p -o /dev/null "$f"; done
    export HOME=$TMPDIR YOTLAND_DIR=$PWD
    for t in tabstack/tests/*_test.lua; do lua "$t" tabstack; done
    lua arpeggio/tests/tree_test.lua .; cd hypr; for t in tests/*_test.lua; do lua "$t" .; done
  '';
  # the design numbers: every size, every glass level, the letters on made-up skies, workspaces and windows drawn small
  design = run "yotland-design" (with pkgs; [ python3 lua5_5 nodejs-slim ffmpeg-headless bash ]) ''
    export HOME=$TMPDIR; cp -r desktop pkgs $TMPDIR; cd $TMPDIR; chmod -R u+w desktop; patchShebangs desktop/bin
    for t in desktop/design/tests/*_test.py; do python3 -B "$t"; done
    for t in desktop/design/tests/*_test.js; do case $t in */settings_test.js) ;; *) node "$t" ;; esac; done
  '';
  # the settings window: every row's command, run with every value; the layout of Exposé
  settings = run "yotland-settings" (with pkgs; [ python3 nodejs-slim ffmpeg-headless procps bash ]) ''
    export HOME=$TMPDIR; cp -r desktop $TMPDIR/desktop; cd $TMPDIR; chmod -R u+w desktop; patchShebangs desktop/bin
    for t in desktop/arpeggio/tests/*_test.js desktop/design/tests/settings_test.js; do node "$t"; done
  '';
  logos = run "yotland-logos" (with pkgs; [ (python3.withPackages (p: [ p.pillow p.numpy ])) librsvg potrace ]) ''
    python3 -B desktop/logos/tests/logos_test.py
  '';
  # the picker's program with our patch: its own tests (we bundle four more shaders), and favourites
  wallpick = run "yotland-wallpick" (with pkgs; [ ffmpeg-headless procps util-linux bash ]) ''
    cp -r ${self.packages.${pkgs.stdenv.hostPlatform.system}.wallpick}/share/wallpick $TMPDIR/app; cd $TMPDIR; chmod -R u+w app
    bash ${self}/desktop/wallpick/tests/fav_test.sh $TMPDIR/app
    mkdir app/tests; sed 's/" 4 shader 2 still/" 7 shader 2 still/' ${self.inputs.wallpick}/tests/engine_test.sh > app/tests/engine_test.sh
    bash app/tests/engine_test.sh
  '';
  # websites as apps: both programs against a web server of their own and stand-ins for Zen, clipboard and notifications
  webapps = run "yotland-webapps" [ (pkgs.python3.withPackages (p: [ p.pillow p.numpy ])) pkgs.lua5_4 self.packages.${pkgs.stdenv.hostPlatform.system}.yot-logos ] ''
    cp -r ${self}/desktop $TMPDIR/d; python3 $TMPDIR/d/webapps/tests/webapp_test.py
  '';
  # the Zen look: in, twice, after an update, out again; and its script at least parses
  zen = run "yotland-zen" (with pkgs; [ python3 gawk nodejs diffutils ]) ''
    bash ${self}/desktop/zen/tests/skin_test.sh; for f in ${self}/desktop/zen/{config.js,newtab/home.js,newtab/machine.js,newtab/bridge.sys.mjs}; do node --check "$f"; done
  '';
  # to-dos and answers against a stand-in: no real service, no real key
  extras = run "yotland-extras" [ pkgs.python3 pkgs.fd ] ''
    for t in extras find_files mend yotland; do python3 -B desktop/bin/tests/"$t"_test.py; done
  '';
  # the update line: what it says and what the menu reads, against a made-up GitHub
  updates = run "yotland-updates" (with pkgs; [ bash jq util-linux findutils ]) "bash tests/updates_test.sh";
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
