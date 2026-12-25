{
  description = "Yotland: a keyboard-first Hyprland desktop for NixOS";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    # Hyprland 0.56.2, its plugins and the shell, all from this one revision. Held back on purpose: the glass tabs do not
    # build on the 0.57 that 26.11 ships. The revision is in the URL, so `nix flake update` leaves it alone.
    nixpkgs-hyprland.url = "github:NixOS/nixpkgs/e158d9ed9b51c98974c5e66e1ba1c9e0255fecaa";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    arpeggio = {
      url = "github:nazzacode/arpeggio/portfolio/usertest"; # its main is older
      flake = false;
    };
    # git+https, because these two repositories are private for now: this way git's own login is used. Then: github:nazzacode/…
    colonnade = {
      url = "git+https://github.com/nazzacode/colonnade?ref=close-maximised"; # one fix, not on main yet
      flake = false;
    };
    wallpick = {
      url = "git+https://github.com/nazzacode/wallpick";
      flake = false;
    };
  };

  outputs = inputs@{ self, nixpkgs, nixpkgs-hyprland, home-manager, arpeggio, colonnade, wallpick }:
    let
      system = "x86_64-linux"; # the only one built and tested
      pkgs = nixpkgs.legacyPackages.${system};
      yotpkgs = import ./pkgs { inherit pkgs wallpick; held = nixpkgs-hyprland.legacyPackages.${system}; };
      module = import ./modules { inherit yotpkgs arpeggio colonnade; root = import ./root.nix { inherit (nixpkgs) lib; }; };
      host = modules: nixpkgs.lib.nixosSystem { inherit system; modules = [ self.nixosModules.default ] ++ modules; };
      vm = self.nixosConfigurations.vm.config.system.build.vm;
    in
    {
      nixosModules = {
        default.imports = [ home-manager.nixosModules.home-manager module ];
        withoutHomeManager = module; # you import your own Home Manager
      };

      packages.${system} = {
        inherit (yotpkgs.stock) hyprland hyprglass hypr-glass-tabs;
        inherit (yotpkgs) dms-shell wallpick hypr-rescue yot-config;
        inherit vm;
        iso = self.nixosConfigurations.iso.config.system.build.isoImage;
        docs = import ./docs/generate.nix { inherit pkgs self colonnade; };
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
