{ config, inputs, ... }:

{
  imports = [
    "${inputs.nixpkgs-stable}/nixos/modules/installer/cd-dvd/installation-cd-minimal.nix"
    ../core/ssh.nix
  ];

  nixpkgs.hostPlatform = "x86_64-linux";

  networking.hostName = "nixos-installer";

  # Silences the 26.05 warning from installation-cd-minimal.nix's ZFS support.
  boot.zfs.forceImportRoot = false;

  users.users.root.openssh.authorizedKeys.keys = config.custom.ssh.yubikeys;

  services = {
    openssh = {
      enable = true;
      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        PermitRootLogin = "prohibit-password";
      };
    };
    avahi = {
      enable = true;
      openFirewall = true;
      publish = {
        enable = true;
        addresses = true;
      };
    };
    qemuGuest.enable = true;
  };
}
