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
    openssh.authorizedKeys.keys = config.custom.ssh.allKeys;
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
    users.voidmethod = import ../../home;
  };
}
