# Boot + impermanence cold-reboot test for pineapple.
# Runs headless in QEMU via `nix flake check` and CI.
# Policy lives in modules/core/invariants.nix; this checks clean boot, zero
# failed units, tmpfs root wipe + /persist survival across reboot, and Gatus.
{ inputs, modules }:
{
  name = "pineapple-base";

  node.specialArgs = { inherit inputs; };
  # Required because modules/server/default.nix sets nixpkgs.hostPlatform explicitly.
  node.pkgsReadOnly = false;

  nodes.pineapple =
    { lib, ... }:
    {
      imports = modules;
      # nixosTest uses virtualisation.fileSystems; simulate tmpfs `/` + ext4 `/persist`.
      disko.enableConfig = false;
      virtualisation = {
        emptyDiskImages = [ 512 ];
        fileSystems = {
          "/" = lib.mkForce {
            fsType = "tmpfs";
            options = [
              "size=1G"
              "mode=755"
            ];
          };
          "/persist" = {
            device = "/dev/vdb";
            fsType = "ext4";
            autoFormat = true;
            neededForBoot = true;
          };
        };
      };
    };

  testScript = builtins.readFile ./pineapple-base.py;
}
