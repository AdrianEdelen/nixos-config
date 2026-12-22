# Media / downloads / untrusted app server (Podman OCI + media storage).
{
  imports = [
    ../../modules/server
    ../../modules/server/disko.nix
    ../../modules/server/containers.nix
  ];

  networking.hostName = "totem";

  # Local VM SSH: ssh -p 2223 voidmethod@127.0.0.1
  virtualisation.vmVariant.virtualisation.forwardPorts = [
    {
      from = "host";
      host.address = "127.0.0.1";
      host.port = 2223;
      guest.port = 22;
    }
  ];

  system.stateVersion = "26.05";
}
