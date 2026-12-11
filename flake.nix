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
    catppuccin = {
      url = "github:catppuccin/nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
  };

  outputs = { self, nixpkgs, disko, sops-nix, home-manager, catppuccin, zen-browser, noctalia }: {
    nixosConfigurations.avalanche = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        disko.nixosModules.disko
        sops-nix.nixosModules.sops
        home-manager.nixosModules.home-manager
        catppuccin.nixosModules.catppuccin
        {
          home-manager.sharedModules = [
            catppuccin.homeModules.catppuccin
            zen-browser.homeModules.beta
            noctalia.homeModules.default
          ];
        }
        ./hosts/avalanche
      ];
    };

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
        avalanche-niri-config = pkgs.runCommand "avalanche-niri-config" {
          nativeBuildInputs = [ pkgs.niri ];
        } ''
          niri validate -c ${avalanche.config.home-manager.users.voidmethod.xdg.configFile."niri/config.kdl".source}
          touch $out
        '';

        # Noctalia's own validator, run on the generated config.toml
        # (the home-manager module runs `noctalia config validate`).
        avalanche-noctalia-config =
          avalanche.config.home-manager.users.voidmethod.xdg.configFile."noctalia/config.toml".source;

        # keyd's own validator, run on the generated /etc/keyd/default.conf.
        avalanche-keyd-config = pkgs.runCommand "avalanche-keyd-config" {
          nativeBuildInputs = [ pkgs.keyd ];
        } ''
          keyd check ${avalanche.config.environment.etc."keyd/default.conf".source}
          touch $out
        '';

        # The extra ACPI tables compile.
        avalanche-acpi-tables = avalanche.config.system.build.acpiOverrideTables;
      };
  };
}