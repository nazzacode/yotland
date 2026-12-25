# docs/generated: keys + menu from the running config, options from the module. Refresh: nix run .#docs-update
{ pkgs, self, colonnade }:
let
  inherit (pkgs) lib;
  eval = self.nixosConfigurations.example;
  doc = pkgs.nixosOptionsDoc {
    options = { inherit (eval.options) yotland; };
    transformOptions = o: o // { declarations = [ ]; };
  };
in
pkgs.runCommand "yotland-docs-generated" { nativeBuildInputs = [ pkgs.lua5_5 ]; } ''
  mkdir $out
  lua ${./keys.lua} ${self}/desktop $out ${colonnade}
  {
    printf '# Options\n\nGenerated from `modules/options.nix`. Do not edit.\n\n'
    sed 's/\\\([.<>_-]\)/\1/g' ${doc.optionsCommonMark} | cat -s
  } > $out/options.md
''
