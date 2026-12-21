{ inputs, ... }:

{
  imports = [
    inputs.disko.nixosModules.disko
    inputs.sops-nix.nixosModules.sops
    ./hardware-configuration.nix
    ./disko.nix
    ./acpi
    ../../modules/nix-settings.nix
    ../../modules/voidmethod.nix
    ../../modules/niri.nix
    ../../modules/yubikey.nix
    ../../modules/ssh.nix
    ../../modules/ai.nix
    ../../modules/notes.nix
  ];

  networking.hostName = "avalanche";
  time.timeZone = "America/New_York";

  # Re-check GitHub refs on every fetch so `nh os switch` right after a push
  # builds that push.
  nix.settings.tarball-ttl = 0;
  nixpkgs.config.allowUnfree = true;
  programs.nh.flake = "github:AdrianEdelen/nixos-config";

  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 10;
  boot.loader.efi.canTouchEfiVariables = true;

  sops.defaultSopsFile = ../../secrets.yaml;
  sops.age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];

  networking.networkmanager.enable = true;
  # Strict filtering drops replies that arrive through a full-tunnel VPN.
  networking.firewall.checkReversePath = "loose";
  hardware.bluetooth.enable = true;
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;

  # Iris Xe. If it misbehaves, "cpu".
  custom.localAi.backend = "vulkan";
  custom.localAi.models = [
    "qwen3:4b"
    "qwen2.5-coder:3b"
  ];
  custom.localAi.shellModel = "qwen2.5-coder:3b";

  custom.notes = {
    user = "voidmethod";
    repo = "git@github.com:AdrianEdelen/notes.git";
  };

  # BIOS/EC/SSD firmware from LVFS: `fwupdmgr refresh && fwupdmgr update`.
  services.fwupd.enable = true;

  system.stateVersion = "26.05";
}
