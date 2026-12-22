# Runtime VM test for the base pineapple host.
# Runs headless in QEMU via `nix flake check` and CI.
# Reuses the host module list from flake.nix so it cannot drift from mkHost.
{ inputs, modules }:
{
  name = "pineapple-base";

  node.specialArgs = { inherit inputs; };
  # Required because hosts/pineapple sets nixpkgs.hostPlatform explicitly.
  node.pkgsReadOnly = false;

  nodes.pineapple = {
    imports = modules;
    # nixosTest provides its own ephemeral rootfs; disko only partitions real disks.
    disko.enableConfig = false;
  };

  testScript = builtins.readFile ./pineapple-base.py;
}
