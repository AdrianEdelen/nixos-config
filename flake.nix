{
  description = "NixOS configurations for avalanche and pineapple";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-26.05";
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs-stable";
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
      pkgsStable = nixpkgs-stable.legacyPackages.${system};

      # Shared baseline modules applied to every host.
      baseModules = [ ./modules/invariants.nix ];

      avalancheModules = [
        ./hosts/avalanche
        ./modules/vm.nix
      ]
      ++ baseModules;

      pineappleModules = [ ./hosts/pineapple ] ++ baseModules;

      mkHost =
        {
          modules,
          pkgsInput ? nixpkgs,
        }:
        pkgsInput.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          inherit modules;
        };

      avalanche = self.nixosConfigurations.avalanche;
      pineapple = self.nixosConfigurations.pineapple;
    in
    {
      nixosConfigurations = {
        avalanche = mkHost { modules = avalancheModules; };
        pineapple = mkHost {
          modules = pineappleModules;
          pkgsInput = nixpkgs-stable;
        };
      };

      # Interactive VM entry points.
      apps.${system} = {
        avalanche-vm = {
          type = "app";
          program = "${avalanche.config.system.build.vm}/bin/run-${avalanche.config.networking.hostName}-vm";
          meta.description = "Boot avalanche in a QEMU test VM";
        };
        pineapple-vm = {
          type = "app";
          program = "${self.checks.${system}.pineapple-base.driverInteractive}/bin/nixos-test-driver";
          meta.description = "Open pineapple's interactive test-driver VM REPL";
        };
      };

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
          pineappleModules
          ;
      };
    };
}
