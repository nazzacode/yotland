{
  description = "Yotland: a keyboard-first Hyprland desktop for NixOS";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    # Hyprland, its plugins and the shell move fast → from unstable, all three from the same revision
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    arpeggio = {
      url = "github:nazzacode/arpeggio";
      flake = false;
    };
  };

  outputs = inputs@{ self, nixpkgs, nixpkgs-unstable, home-manager, arpeggio }:
    let
      system = "x86_64-linux"; # the only one built and tested
      pkgs = nixpkgs.legacyPackages.${system};
      yotpkgs = import ./pkgs { inherit pkgs; unstable = nixpkgs-unstable.legacyPackages.${system}; };
      module = import ./modules { inherit yotpkgs arpeggio; root = import ./root.nix { inherit (nixpkgs) lib; }; };
      host = modules: nixpkgs.lib.nixosSystem { inherit system; modules = [ self.nixosModules.default ] ++ modules; };
      vm = self.nixosConfigurations.vm.config.system.build.vm;
    in
    {
      nixosModules = {
        default.imports = [ home-manager.nixosModules.home-manager module ];
        withoutHomeManager = module; # you import your own Home Manager
      };

      packages.${system} = {
        inherit (yotpkgs) hyprland hyprglass hypr-glass-tabs dms-shell livewall wallpick hypr-rescue yot-config;
        inherit vm;
        iso = self.nixosConfigurations.iso.config.system.build.isoImage;
        docs = import ./docs/generate.nix { inherit pkgs self; };
        default = vm;
      };

      apps.${system} = rec {
        vm = { type = "app"; program = "${self.packages.${system}.vm}/bin/run-yotland-vm"; meta.description = "Try the desktop in a virtual machine"; };
        docs-update = {
          type = "app";
          program = "${pkgs.writeShellScript "docs-update" "install -Dm644 -t docs/generated ${self.packages.${system}.docs}/*"}";
          meta.description = "Regenerate docs/generated";
        };
        default = vm;
      };

      nixosConfigurations = {
        example = host [ ./examples/minimal/configuration.nix ];
        vm = host [ ./tests/vm.nix ];
        iso = host [ ./tests/iso.nix ];
      };

      checks.${system} = import ./tests { inherit pkgs self; };

      devShells.${system}.default = pkgs.mkShell {
        packages = [ pkgs.lua5_5 pkgs.python3 ];
        shellHook = "git config core.hooksPath .githooks";
      };
    };
}
