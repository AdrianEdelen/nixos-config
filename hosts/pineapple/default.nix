# Core infra / trusted server (pure native NixOS — no Podman/untrusted apps).
{
  imports = [
    ../../modules/server.nix
    ../../modules/server-disko.nix
    ./services/gatus.nix
  ];

  networking.hostName = "pineapple";

  # Local VM SSH: ssh -p 2222 voidmethod@127.0.0.1
  virtualisation.vmVariant.virtualisation.forwardPorts = [
    {
      from = "host";
      host.address = "127.0.0.1";
      host.port = 2222;
      guest.port = 22;
    }
  ];

  system.stateVersion = "26.05";
}
