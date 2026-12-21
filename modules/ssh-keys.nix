# Single source of truth for SSH authorized keys, scoped by role.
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
  inherit yubikeys;
  all = avalanche ++ yubikeys;
}
