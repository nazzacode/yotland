# yot-logos: every logo on the desktop, one program (desktop/logos/README.md). `yot-icons`, its old name, still works
{ lib, symlinkJoin, writers, python3Packages, librsvg, potrace }:
symlinkJoin {
  name = "yot-logos";
  paths = [
    (writers.writePython3Bin "yot-logos" {
      libraries = with python3Packages; [ pillow numpy ];
      flakeIgnore = [ "E" "W" ];
      makeWrapperArgs = [ "--prefix" "PATH" ":" (lib.makeBinPath [ librsvg potrace ]) ];
    } (builtins.readFile ./yot-logos.py))
  ];
  postBuild = "ln -s yot-logos $out/bin/yot-icons";
  meta.mainProgram = "yot-logos";
}
