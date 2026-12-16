{
  description = "NixOS configurations";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    # Servers follow the stable release.
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-26.05";
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-stable,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};

      # A NixOS system from a hosts/<name> folder. Every host can also boot as
      # a test VM (modules/vm.nix).
      mkHost =
        channel: path:
        channel.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = [
            path
            ./modules/vm.nix
          ];
        };

      avalanche = self.nixosConfigurations.avalanche;
    in
    {
      nixosConfigurations = {
        avalanche = mkHost nixpkgs ./hosts/avalanche;
        pineapple = mkHost nixpkgs-stable ./hosts/pineapple;
      };

      # `nix run .#<host>-vm` for every host.
      apps.${system} = nixpkgs.lib.mapAttrs' (name: host: {
        name = "${name}-vm";
        value = {
          type = "app";
          program = "${host.config.system.build.vm}/bin/run-${host.config.networking.hostName}-vm";
          meta.description = "Boot ${name} in a QEMU test VM";
        };
      }) self.nixosConfigurations;

      # Tools for working on this repo: `nix develop` or `nix-shell`.
      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          nh
          sops
          age-plugin-yubikey
          ssh-to-age
          nixos-anywhere
          yubikey-manager
          nixfmt
        ];
      };

      formatter.${system} = pkgs.nixfmt-tree;

      # `nix flake check` evaluates every system and builds these. CI runs it too.
      checks.${system} = import ./checks.nix {
        inherit self pkgs avalanche;
        inherit (self.nixosConfigurations) pineapple;
        pkgsStable = nixpkgs-stable.legacyPackages.${system};
      };
    };
}
