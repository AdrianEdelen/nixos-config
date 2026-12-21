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
    ../../modules/nix-settings.nix
    ../../modules/ssh.nix
  ];

  nixpkgs.hostPlatform = "x86_64-linux";

  networking.hostName = "pineapple";
  networking.useDHCP = lib.mkDefault true;
  time.timeZone = "America/New_York";

  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 10;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.initrd.availableKernelModules = [
    "virtio_pci"
    "virtio_scsi"
    "virtio_blk"
    "sd_mod"
    "ahci"
    "xhci_pci"
    "usbhid"
  ];

  zramSwap = {
    enable = true;
    memoryPercent = 50;
  };

  # Proxmox guest: clean ACPI shutdowns and filesystem freeze for snapshots.
  services.qemuGuest.enable = true;

  # Key-only access via YubiKey FIDO2 resident keys (excludes avalanche's key).
  users.mutableUsers = false;
  users.users.voidmethod = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    openssh.authorizedKeys.keys = (import ../../modules/ssh-keys.nix).yubikeys;
  };
  security.sudo.wheelNeedsPassword = false;

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  # Minimal break-glass base tooling; interactive user tools belong per-user.
  environment.systemPackages = with pkgs; [
    git
    vim
    curl
  ];

  system.stateVersion = "26.05";
}
