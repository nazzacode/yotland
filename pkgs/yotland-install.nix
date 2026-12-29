# The installer, and the lock file it writes: the installed system gets the version on the stick, whose programs are there
# ready-made. A later `nix flake update` goes to GitHub as usual.
{ lib, writeShellApplication, writeText, makeDesktopItem, symlinkJoin, nixos-install-tools, nix, util-linux, gnused, gawk, gnugrep
, coreutils, curl, dosfstools, e2fsprogs, efibootmgr, lvm2, systemd, networkmanager, xkeyboard_config, tzdata, ghostty, self }:
let
  own = lib.importJSON ../flake.lock;
  # this repository becomes one input of the new machine's flake, so its own inputs move one step down
  down = lib.mapAttrs (_: n: n // lib.optionalAttrs (n ? inputs) {
    inputs = lib.mapAttrs (_: i: if lib.isList i then [ "yotland" ] ++ i else i) n.inputs;
  }) (removeAttrs own.nodes [ "root" ]);
  original = { type = "github"; owner = "nazzacode"; repo = "yotland"; };
  locked = { inherit (self) lastModified narHash; } // (if self ? rev then original // { inherit (self) rev; }
    else { type = "path"; path = self.outPath; }); # built from a changed checkout: only for trying it out
  lock = writeText "flake.lock" (builtins.toJSON {
    inherit (own) version;
    root = "root";
    nodes = down // {
      root.inputs.yotland = "yotland";
      yotland = { inherit original locked; inherit (own.nodes.root) inputs; };
    };
  });
  tool = writeShellApplication {
    name = "yotland-install";
    runtimeInputs = [ nixos-install-tools nix util-linux gnused gawk gnugrep coreutils curl dosfstools e2fsprogs efibootmgr lvm2 systemd networkmanager ];
    runtimeEnv = {
      YOTLAND_LOCK = lock;
      YOTLAND_SOURCES = toString ([ self.outPath ] ++ map (i: i.outPath) (lib.attrValues self.inputs));
      YOTLAND_LAYOUTS = "${xkeyboard_config}/share/X11/xkb/rules/base.lst";
      YOTLAND_ZONES = "${tzdata}/share/zoneinfo";
    };
    excludeShellChecks = [ "SC2143" "SC2001" "SC2012" ];
    text = builtins.readFile ../scripts/yotland-install.sh;
  };
  item = makeDesktopItem {
    name = "yotland-install";
    desktopName = "Install Yotland";
    comment = "Put Yotland on this computer";
    exec = "${lib.getExe ghostty} -e /run/wrappers/bin/sudo ${lib.getExe tool}";
    icon = "drive-harddisk";
    categories = [ "System" ];
  };
in
symlinkJoin { name = "yotland-install"; paths = [ tool item ]; meta.mainProgram = "yotland-install"; }
