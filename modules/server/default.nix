# Shared baseline for headless NixOS servers (pineapple, totem, etc.).
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    inputs.disko.nixosModules.disko
    ./appdata.nix
    ./impermanence.nix
  ];

  nixpkgs.hostPlatform = "x86_64-linux";

  networking.useDHCP = lib.mkDefault true;
  time.timeZone = "America/New_York";

  boot = {
    loader = {
      systemd-boot = {
        enable = true;
        configurationLimit = 10;
        editor = false;
      };
      efi.canTouchEfiVariables = true;
    };
    initrd.availableKernelModules = [
      "virtio_pci"
      "virtio_scsi"
      "virtio_blk"
      "sd_mod"
      "ahci"
      "xhci_pci"
      "usbhid"
    ];
  };

  zramSwap = {
    enable = true;
    memoryPercent = 50;
  };

  # Trim NixOS docs on headless servers.
  documentation.nixos.enable = false;

  # Proxmox guest: clean ACPI shutdowns and filesystem freeze for snapshots.
  services.qemuGuest.enable = true;

  # Key-only access via YubiKey FIDO2 resident keys (excludes avalanche's key).
  users.mutableUsers = false;
  users.users.voidmethod = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    openssh.authorizedKeys.keys = config.custom.ssh.yubikeys;
  };
  security.sudo = {
    wheelNeedsPassword = false;
    execWheelOnly = true;
  };

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
      AllowUsers = [ "voidmethod" ];
      X11Forwarding = false;
    };
  };

  # Minimal break-glass base tooling; interactive user tools belong per-user.
  environment.systemPackages = with pkgs; [
    git
    vim
    curl
  ];

  # Local interactive VM defaults (`nix run .#<host>-vm`).
  # Each host sets its own localhost-only SSH forward port so multiple VMs can
  # run side-by-side without colliding.
  virtualisation.vmVariant = {
    disko.enableConfig = false;
    virtualisation = {
      memorySize = 2048;
      cores = 2;
      graphics = false;
    };
  };
}
