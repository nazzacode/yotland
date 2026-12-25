# yot-icons: every app icon on one canvas, size and corner; styles glass | colour | tint | off. See yot-icons.py
{ writers, python3Packages, librsvg, lib }:
writers.writePython3Bin "yot-icons" {
  libraries = with python3Packages; [ pillow numpy ];
  flakeIgnore = [ "E" "W" ];
  makeWrapperArgs = [ "--prefix" "PATH" ":" (lib.makeBinPath [ librsvg ]) ];
} (builtins.readFile ./yot-icons.py)
