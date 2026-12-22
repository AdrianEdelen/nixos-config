# Single owner for cross-host SSH trust: known host keys + authorized user keys.
{ lib, ... }:

let
  yubikeys = [
    "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIKiaW3UoKL485P5KoKMr2ZQryPy+encWf+tn9qBktJbpAAAADXNzaDp5dWJpa2V5LTI="
    "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIOcfjDN9OUA9vBmC0MpdKwpJbSN7xQDVSp5egCRHaT1wAAAADXNzaDp5dWJpa2V5LTE="
  ];
  avalanche = [
    "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIIJ9Lq7JVrZYQ0Lz4oSEk80VyyI0zi1yDaCIHwcAap7FAAAADXNzaDphdmFsYW5jaGU="
  ];
in
{
  options.custom.ssh = {
    yubikeys = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = yubikeys;
      readOnly = true;
      description = "Hardware YubiKey FIDO2 SSH public keys (trusted on servers).";
    };
    allKeys = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = avalanche ++ yubikeys;
      readOnly = true;
      description = "All SSH public keys including the workstation key.";
    };
  };

  config = {
    # Trusted server host keys shared by every host.
    # Add a host with: ssh-keyscan -t ed25519 <host>
    programs.ssh.knownHosts = {
      "github.com".publicKey =
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";
    };
  };
}
