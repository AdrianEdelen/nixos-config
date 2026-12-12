{
  config,
  lib,
  pkgs,
  ...
}:

let
  palette = import ./palette.nix;
in
{
  imports = [
    ./hardware-configuration.nix
    ./disko.nix
    ./acpi-override.nix
    ./ai.nix
  ];

  #sops and encryption configuration
  sops.defaultSopsFile = ../../secrets.yaml;
  sops.age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
  sops.secrets.PASSWORD_HASH.neededForUsers = true;

  # swayosd: lets the video group set screen brightness (OSD brightness keys).
  services.udev.packages = [
    pkgs.yubikey-personalization
    pkgs.swayosd
  ];
  # Smart-card access to the YubiKey: PIV (age-plugin-yubikey), OATH, OpenPGP.
  services.pcscd.enable = true;
  # ssh built without smart-card support in libfido2. Otherwise ssh also sees
  # the YubiKey through pcscd, as a second device, and makes you touch to pick
  # one; if it picks the smart card, signing fails ("requested feature not
  # supported"). FIDO2 only works over the USB HID interface anyway.
  programs.ssh.package = pkgs.openssh.override {
    libfido2 = pkgs.libfido2.override { withPcsclite = false; };
  };

  # Firmware updates (BIOS, EC, etc.) via LVFS: `fwupdmgr refresh && fwupdmgr update`
  services.fwupd.enable = true;

  # GitHub's SSH host key, so the first `git push` doesn't ask to trust it.
  # From https://api.github.com/meta (ssh_keys).
  programs.ssh.knownHosts."github.com".publicKey =
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";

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
  # niri: a quick tap of left Super sends Super+Space (the fuzzel launcher);
  # holding it past 200ms, or pressing another key with it, makes it a normal
  # Super. The timeout keeps Super+mouse-drag from opening the launcher.
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings.main.leftmeta = "overloadt2(meta, M-space, 200)";
    };
  };

  # Battery, Bluetooth and power-profile info for the bar.
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;
  hardware.bluetooth.enable = true;
  networking.networkmanager.enable = true;

  time.timeZone = "America/New_York";

  # Niri + a minimal text login screen (tuigreet on greetd).
  programs.niri.enable = true;
  services.greetd = {
    enable = true;
    useTextGreeter = true; # keep boot messages from drawing over the greeter
    settings.default_session.command = lib.concatStringsSep " " [
      "${pkgs.tuigreet}/bin/tuigreet"
      "--sessions ${config.services.displayManager.sessionData.desktops}/share/wayland-sessions"
      "--remember --remember-session"
      "--time --time-format '%a %d %b  %H:%M'"
      "--asterisks --battery"
      "--window-padding 2"
      "--theme 'border=cyan;title=cyan;prompt=green;input=white;time=darkgray;action=darkgray;button=cyan'"
    ];
  };
  # Lock screen (configured in home-manager) needs a PAM service to check the
  # password.
  security.pam.services.hyprlock = { };

  # Console colors: the 16 terminal colors of the text console, set to the
  # Eldritch palette. tuigreet's named colors (cyan, green, darkgray...) and its
  # background come from these, so the login screen matches the desktop.
  console.colors =
    with palette;
    map strip [
      bg
      red
      green
      yellow
      purple
      pink
      cyan
      fg
      comment
      brightRed
      brightGreen
      brightYellow
      brightPurple
      brightPink
      brightCyan
      brightWhite
    ];

  # Keyring: oo7 instead of gnome-keyring (which programs.niri turns on). oo7 is
  # a small daemon with no UI that provides the same Secret Service API apps use
  # to store logins. Unlocked with the login password at the login screen.
  services.gnome.gnome-keyring.enable = false;
  services.oo7.enable = true;
  security.pam.services.greetd.oo7.enable = true;
  xdg.portal.config.niri."org.freedesktop.impl.portal.Secret" = lib.mkForce "oo7-portal";

  # nh: rebuild with `nh os switch`, weekly cleanup of old generations
  programs.nh = {
    enable = true;
    flake = "github:AdrianEdelen/nixos-config";
    clean.enable = true;
    clean.extraArgs = "--keep-since 14d --keep 5";
  };

  # Flakes + unfree packages
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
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
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
    ]; # video: screen brightness
    hashedPasswordFile = config.sops.secrets.PASSWORD_HASH.path;
    openssh.authorizedKeys.keys = [
      "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIIJ9Lq7JVrZYQ0Lz4oSEk80VyyI0zi1yDaCIHwcAap7FAAAADXNzaDphdmFsYW5jaGU="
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
