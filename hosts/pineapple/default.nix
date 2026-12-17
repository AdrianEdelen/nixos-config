{
  inputs,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    inputs.disko.nixosModules.disko
    ./disko.nix
    ./gatus.nix
    ../../modules/nix-settings.nix
    ../../modules/ssh.nix
    ../../modules/media-share.nix
  ];

  nixpkgs.hostPlatform = "x86_64-linux";

  networking.hostName = "pineapple";
  # DHCP with a reservation on the router.
  networking.useDHCP = lib.mkDefault true;
  time.timeZone = "America/New_York";

  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 10;
  boot.loader.efi.canTouchEfiVariables = true;
  # The root disk is on virtio-scsi and is invisible at boot without these.
  boot.initrd.availableKernelModules = [
    "virtio_pci"
    "virtio_scsi"
    "virtio_blk"
    "sd_mod"
    "ahci"
    "xhci_pci"
    "usbhid"
  ];
  zramSwap.enable = true;

  # Proxmox guest: clean shutdowns and consistent snapshots.
  services.qemuGuest.enable = true;

  users.users.adrian = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    openssh.authorizedKeys.keys = [
      "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIOcfjDN9OUA9vBmC0MpdKwpJbSN7xQDVSp5egCRHaT1wAAAADXNzaDp5dWJpa2V5LTE= yubikey-1"
      "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIKiaW3UoKL485P5KoKMr2ZQryPy+encWf+tn9qBktJbpAAAADXNzaDp5dWJpa2V5LTI= yubikey-2"
    ];
  };
  services.openssh.settings.PermitRootLogin = "no";
  # No password is set, so sudo can't ask for one.
  security.sudo.wheelNeedsPassword = false;

  deadbolt.mediaShare.enable = true;

  # Merging to main is the deploy: the machine switches itself every 10 minutes.
  system.autoUpgrade = {
    enable = true;
    flake = "github:AdrianEdelen/nixos-config#pineapple";
    dates = "*:0/10";
    randomizedDelaySec = "2min";
    allowReboot = false;
  };

  environment.systemPackages = with pkgs; [
    git
    vim
    curl
  ];

  # `nix run .#pineapple-vm`: no Unraid there, and a password to log in with.
  virtualisation.vmVariant = {
    deadbolt.mediaShare.enable = lib.mkForce false;
    system.autoUpgrade.enable = lib.mkForce false;
    users.users.adrian.password = "test";
  };

  system.stateVersion = "26.05";
}
