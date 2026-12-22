{ inputs, ... }:

{
  imports = [
    inputs.disko.nixosModules.disko
    inputs.sops-nix.nixosModules.sops
    ./hardware-configuration.nix
    ./disko.nix
    ./acpi
    ../../modules/desktop/voidmethod.nix
    ../../modules/desktop/niri.nix
    ../../modules/desktop/yubikey.nix
    ../../modules/desktop/ai.nix
    ../../modules/desktop/notes.nix
  ];

  time.timeZone = "America/New_York";

  # Re-check GitHub refs on every fetch so `nh os switch` right after a push
  # builds that push.
  nix.settings.tarball-ttl = 0;
  nixpkgs.config.allowUnfree = true;
  programs.nh.flake = "github:AdrianEdelen/nixos-config";

  boot.loader = {
    systemd-boot = {
      enable = true;
      configurationLimit = 10;
    };
    efi.canTouchEfiVariables = true;
  };

  sops = {
    defaultSopsFile = ../../secrets.yaml;
    age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
  };

  networking = {
    hostName = "avalanche";
    networkmanager.enable = true;
    # Strict filtering drops replies that arrive through a full-tunnel VPN.
    firewall.checkReversePath = "loose";
  };

  hardware.bluetooth.enable = true;

  services = {
    upower.enable = true;
    power-profiles-daemon.enable = true;
    # BIOS/EC/SSD firmware from LVFS: `fwupdmgr refresh && fwupdmgr update`.
    fwupd.enable = true;
  };

  custom = {
    # Iris Xe. If it misbehaves, "cpu".
    localAi = {
      backend = "vulkan";
      models = [
        "qwen3:4b"
        "qwen2.5-coder:3b"
      ];
      shellModel = "qwen2.5-coder:3b";
    };

    notes = {
      user = "voidmethod";
      repo = "git@github.com:AdrianEdelen/notes.git";
    };
  };

  system.stateVersion = "26.05";
}
