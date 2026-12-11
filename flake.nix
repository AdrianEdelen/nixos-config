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

  outputs = { self, nixpkgs, disko, sops-nix, home-manager, zen-browser }:
  let
    # Modules every host gets.
    common = [
      disko.nixosModules.disko
      sops-nix.nixosModules.sops
      home-manager.nixosModules.home-manager
      { home-manager.sharedModules = [ zen-browser.homeModules.beta ]; }
    ];
    host = path: nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = common ++ [ path ];
    };
  in
  {
    # The ThinkPad.
    nixosConfigurations.avalanche = host ./hosts/avalanche;
    # The ThinkPad's config in a test VM on the desktop.
    nixosConfigurations.avalanche-vm = host ./hosts/avalanche-vm;

    # Tools for working on this repo: `nix develop` (or `nix-shell`, via
    # shell.nix). Includes everything the README's procedures use.
    devShells.x86_64-linux.default =
      let pkgs = nixpkgs.legacyPackages.x86_64-linux; in
      pkgs.mkShell {
        packages = with pkgs; [
          nh                 # build/switch/diff (nh os switch .)
          sops               # edit secrets.yaml
          age-plugin-yubikey # lets sops use the YubiKeys
          ssh-to-age         # turn a host SSH key into an age recipient
          nixos-anywhere     # fresh installs over SSH
          yubikey-manager    # ykman: YubiKey info, PIN retries
        ];
      };

    # Test VM of the laptop config: `nix run .#avalanche-vm` (see hosts/avalanche-vm).
    apps.x86_64-linux.avalanche-vm = {
      type = "app";
      program = "${self.nixosConfigurations.avalanche-vm.config.system.build.vm}/bin/run-avalanche-vm-vm";
      meta.description = "Boot the avalanche config in a QEMU test VM";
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