# Boot smoke test for pineapple.
# Runs headless in QEMU via `nix flake check` and CI.
# Policy lives in modules/invariants.nix; this only checks that the system
# boots cleanly with zero failed systemd units.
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
