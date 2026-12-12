{
  description = "Avalanche configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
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
      disko,
      sops-nix,
      home-manager,
      zen-browser,
    }:
    {
      nixosConfigurations.avalanche = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          disko.nixosModules.disko
          sops-nix.nixosModules.sops
          home-manager.nixosModules.home-manager
          { home-manager.sharedModules = [ zen-browser.homeModules.beta ]; }
          ./hosts/avalanche
        ];
      };

      # `nix fmt` formats every .nix file in the repo with nixfmt (the same
      # formatter VS Code uses on save).
      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt-tree;

      # Run with `nix flake check`. Also run by CI (.github/workflows/check.yml).
      # nixosConfigurations are evaluated by `nix flake check` automatically;
      # these add checks that need building.
      checks.x86_64-linux =
        let
          avalanche = self.nixosConfigurations.avalanche;
          pkgs = avalanche.pkgs;
        in
        {
          # niri's own validator, run on the config.kdl home-manager generates.
          avalanche-niri-config =
            pkgs.runCommand "avalanche-niri-config"
              {
                nativeBuildInputs = [ pkgs.niri ];
              }
              ''
                niri validate -c ${
                  avalanche.config.home-manager.users.voidmethod.xdg.configFile."niri/config.kdl".source
                }
                touch $out
              '';

          # keyd's own validator, run on the generated /etc/keyd/default.conf.
          avalanche-keyd-config =
            pkgs.runCommand "avalanche-keyd-config"
              {
                nativeBuildInputs = [ pkgs.keyd ];
              }
              ''
                keyd check ${avalanche.config.environment.etc."keyd/default.conf".source}
                touch $out
              '';

          # Every .nix file is formatted with nixfmt (`nix fmt` fixes it).
        formatting = pkgs.runCommand "formatting" {
          nativeBuildInputs = [ pkgs.nixfmt ];
        } ''
          cd ${self}
          find . -name '*.nix' -exec nixfmt --check {} +
          touch $out
        '';

        # The extra ACPI tables compile.
          avalanche-acpi-tables = avalanche.config.system.build.acpiOverrideTables;
        };
    };
}
