{
  description = "NixOS configurations for avalanche, pineapple, and totem";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-26.05";
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs-stable";
    };
    impermanence.url = "github:nix-community/impermanence";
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
      pkgsStable = nixpkgs-stable.legacyPackages.${system};

      # Shared core modules enforced on every host by mkHost.
      baseModules = [
        ./modules/core/invariants.nix
        ./modules/core/nix-settings.nix
        ./modules/core/ssh.nix
      ];

      avalancheModules = [
        ./hosts/avalanche
        ./modules/desktop/vm.nix
      ];

      pineappleModules = [ ./hosts/pineapple ];
      totemModules = [ ./hosts/totem ];

      mkHost =
        {
          modules,
          pkgsInput ? nixpkgs,
        }:
        pkgsInput.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = modules ++ baseModules;
        };

      avalanche = self.nixosConfigurations.avalanche;
      pineapple = self.nixosConfigurations.pineapple;
      totem = self.nixosConfigurations.totem;
    in
    {
      nixosConfigurations = {
        avalanche = mkHost { modules = avalancheModules; };
        pineapple = mkHost {
          modules = pineappleModules;
          pkgsInput = nixpkgs-stable;
        };
        totem = mkHost {
          modules = totemModules;
          pkgsInput = nixpkgs-stable;
        };
      };

      # Interactive QEMU VM entry points: `nix run .#<host>-vm` for every host.
      apps.${system} = nixpkgs.lib.mapAttrs' (name: host: {
        name = "${name}-vm";
        value = {
          type = "app";
          program = "${host.config.system.build.vm}/bin/run-${host.config.networking.hostName}-vm";
          meta.description = "Boot ${name} in a QEMU test VM";
        };
      }) self.nixosConfigurations;

      # On-demand installer ISO (`nix build .#installer-iso`). Lives under
      # legacyPackages so `nix flake check` doesn't build a ~1 GB ISO on every CI run.
      legacyPackages.${system}.installer-iso =
        (nixpkgs-stable.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = [ ./modules/server/installer-iso.nix ];
        }).config.system.build.isoImage;

      # Tools for working on this repo: `nix develop`.
      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          nh
          sops
          age-plugin-yubikey
          ssh-to-age
          nixos-anywhere
          yubikey-manager
          nixfmt
          deadnix
          statix
          nix-prefetch-docker
        ];
      };

      formatter.${system} = pkgs.nixfmt-tree;

      # `nix flake check` evaluates every system and builds these. CI runs it too.
      checks.${system} = import ./checks.nix {
        inherit
          self
          inputs
          pkgs
          pkgsStable
          avalanche
          pineapple
          totem
          ;
        pineappleModules = pineappleModules ++ baseModules;
        totemModules = totemModules ++ baseModules;
      };
    };
}
