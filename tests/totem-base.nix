# Boot smoke test for totem.
# Runs headless in QEMU via `nix flake check` and CI.
# Policy lives in modules/invariants.nix; this checks clean boot, zero failed
# systemd units, and Podman runtime readiness.
{ inputs, modules }:
{
  name = "totem-base";

  node.specialArgs = { inherit inputs; };
  # Required because modules/server.nix sets nixpkgs.hostPlatform explicitly.
  node.pkgsReadOnly = false;

  nodes.totem = {
    imports = modules;
    # nixosTest provides its own ephemeral rootfs; disko only partitions real disks.
    disko.enableConfig = false;
  };

  testScript = builtins.readFile ./totem-base.py;
}
