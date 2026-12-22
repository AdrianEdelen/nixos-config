{ pkgs, ... }:

{
  services.udev.packages = [ pkgs.yubikey-personalization ];

  # Smart-card access (PIV for age-plugin-yubikey, OATH, OpenPGP).
  services.pcscd.enable = true;

  # Without this, ssh also sees the YubiKey through pcscd as a second device,
  # asks for a touch to pick one, and fails if it picks the smart card. FIDO2
  # only works over USB HID anyway.
  programs.ssh.package = pkgs.openssh.override {
    libfido2 = pkgs.libfido2.override { withPcsclite = false; };
  };
}
