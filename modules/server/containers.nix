# Baseline Podman runtime for OCI containers (used on totem).
{
  virtualisation.podman = {
    enable = true;
    autoPrune.enable = true;
  };

  virtualisation.oci-containers.backend = "podman";

  # Persist extracted image layers/containers across ephemeral-root reboots.
  environment.persistence."/persist".directories = [ "/var/lib/containers" ];
}
