{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

{
  imports = [ inputs.home-manager.nixosModules.home-manager ];

  sops.secrets.PASSWORD_HASH.neededForUsers = true;

  users.mutableUsers = false;
  users.users.voidmethod = {
    isNormalUser = true;
    shell = pkgs.fish;
    extraGroups = [
      "wheel"
      "networkmanager"
      "video" # screen brightness
    ];
    hashedPasswordFile = config.sops.secrets.PASSWORD_HASH.path;
    openssh.authorizedKeys.keys = [
      "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIIJ9Lq7JVrZYQ0Lz4oSEk80VyyI0zi1yDaCIHwcAap7FAAAADXNzaDphdmFsYW5jaGU="
      "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIKiaW3UoKL485P5KoKMr2ZQryPy+encWf+tn9qBktJbpAAAADXNzaDp5dWJpa2V5LTI="
      "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIOcfjDN9OUA9vBmC0MpdKwpJbSN7xQDVSp5egCRHaT1wAAAADXNzaDp5dWJpa2V5LTE="
    ];
  };

  # The VM can't decrypt secrets, so it gets a test password.
  virtualisation.vmVariant.users.users.voidmethod = {
    hashedPasswordFile = lib.mkForce null;
    password = "test";
  };

  # A login shell has to be enabled system-wide too, so NixOS sets up its
  # environment.
  programs.fish.enable = true;

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "backup";
    extraSpecialArgs = { inherit inputs; };
    users.voidmethod = import ../home;
  };
}
