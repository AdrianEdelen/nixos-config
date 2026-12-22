# Server impermanence: `/` resets on every reboot (tmpfs); only paths declared
# here under /persist survive. Keeps "no system backups, only appdata" enforced
# at the filesystem level.
{ inputs, ... }:

{
  imports = [ inputs.impermanence.nixosModules.impermanence ];

  # Store the SSH host key directly under /persist so sshd-keygen creates it
  # cleanly on first boot (no 0-byte bind-mount trap) and sops-nix can read it
  # before impermanence bind mounts run.
  services.openssh.hostKeys = [
    {
      path = "/persist/etc/ssh/ssh_host_ed25519_key";
      type = "ed25519";
    }
  ];

  # Bound journald disk usage on /persist.
  services.journald.extraConfig = ''
    SystemMaxUse=500M
  '';

  environment.persistence."/persist" = {
    hideMounts = true;
    directories = [
      "/var/lib/nixos"
      "/var/log/journal"
      "/srv/appdata"
    ];
  };
}
