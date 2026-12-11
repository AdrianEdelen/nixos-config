{ config, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./disko.nix
    ./acpi-override.nix
  ];

  #sops and encryption configuration
  sops.defaultSopsFile = ../../secrets.yaml;
  sops.age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
  sops.secrets.PASSWORD_HASH.neededForUsers = true;

  services.udev.packages = [ pkgs.yubikey-personalization ];
  services.pcscd.enable = true;

  # Firmware updates (BIOS, EC, etc.) via LVFS: `fwupdmgr refresh && fwupdmgr update`
  services.fwupd.enable = true;

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
    };
  };

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "avalanche";

  # Tap Super alone to open the launcher (like COSMIC/GNOME). keyd remaps below
  # niri: a quick tap of left Super sends Super+Space (Noctalia's launcher);
  # holding it past 200ms, or pressing another key with it, makes it a normal
  # Super. The timeout keeps Super+mouse-drag from opening the launcher.
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings.main.leftmeta = "overloadt2(meta, M-space, 200)";
    };
  };

  # Services Noctalia uses for its battery, Bluetooth and power-profile widgets.
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;
  hardware.bluetooth.enable = true;
  networking.networkmanager.enable = true;

  time.timeZone = "America/New_York";

  # Niri + Noctalia's login screen (runs on greetd). Its colours, wallpaper and
  # font follow the shell via Noctalia: Settings -> Security -> Noctalia Greeter
  # -> Sync (voidmethod may sync without a password prompt).
  programs.niri.enable = true;
  services.displayManager.noctalia-greeter = {
    enable = true;
    passwordlessSyncUsers = [ "voidmethod" ];
    settings = {
      session.default = "Niri";
      user.default = "voidmethod";
    };
  };
  # Unlock the GNOME keyring (enabled by programs.niri) with the login password,
  # so apps can use saved secrets without a separate unlock prompt.
  security.pam.services.greetd.enableGnomeKeyring = true;

  # nh: rebuild with `nh os switch`, weekly cleanup of old generations
  programs.nh = {
    enable = true;
    flake = "github:AdrianEdelen/nixos-config";
    clean.enable = true;
    clean.extraArgs = "--keep-since 14d --keep 5";
  };

  # Flakes + unfree packages
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  # Always check GitHub for the latest commit (default caches refs for 1h),
  # so `nh os switch` right after a push builds that push.
  nix.settings.tarball-ttl = 0;
  nixpkgs.config.allowUnfree = true;

  # fish must be enabled system-wide (not only in home-manager) when it's a
  # login shell, so NixOS sets up PATH and the environment for it.
  programs.fish.enable = true;

  # Needed for home-manager's dconf settings (GTK dark mode).
  programs.dconf.enable = true;

  # User setup
  users.mutableUsers = false;
  users.users.voidmethod = {
    isNormalUser = true;
    shell = pkgs.fish;
    extraGroups = [ "wheel" "networkmanager" ];
    hashedPasswordFile = config.sops.secrets.PASSWORD_HASH.path;
    openssh.authorizedKeys.keys = [
      "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIKiaW3UoKL485P5KoKMr2ZQryPy+encWf+tn9qBktJbpAAAADXNzaDp5dWJpa2V5LTI="
      "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIOcfjDN9OUA9vBmC0MpdKwpJbSN7xQDVSp5egCRHaT1wAAAADXNzaDp5dWJpa2V5LTE="
    ];
  };

  # Per-user config (dotfiles, user packages) via home-manager
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "backup";
    users.voidmethod = import ./home.nix;
  };

  # System-wide tools. Terminal and launcher are installed per user in home.nix.
  environment.systemPackages = with pkgs; [
    git
    # X11 app support: niri starts it automatically when an X11 app needs it.
    xwayland-satellite
  ];

  # Electron/Chromium apps (VS Code, etc.) run natively on Wayland.
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  system.stateVersion = "26.05";
}