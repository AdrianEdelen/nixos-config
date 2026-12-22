# Shared growable GPT layout with tmpfs root (impermanence) for Proxmox server VMs.
# Layout: 512M ESP (/boot) + single 100% ext4 partition (/nix, with /persist bind-mounted
# from /nix/persist). Override disko.devices.disk.main.device per host for bare metal.
{ config, lib, ... }:

{
  disko.devices = {
    nodev."/" = {
      fsType = "tmpfs";
      mountOptions = [
        "size=1G"
        "defaults"
        "mode=755"
      ];
    };

    disk.main = {
      device = lib.mkDefault "/dev/sda";
      type = "disk";
      content = {
        type = "gpt";
        partitions = {
          ESP = {
            priority = 1;
            size = "512M";
            type = "EF00";
            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot";
              mountOptions = [ "umask=0077" ];
            };
          };
          nix = {
            size = "100%";
            content = {
              type = "filesystem";
              format = "ext4";
              mountpoint = "/nix";
              mountOptions = [
                "defaults"
                "discard"
              ];
              # Ensure /nix/persist exists before first boot; X-mount.mkdir only
              # creates the bind target (/persist), not the source directory.
              postMountHook = "mkdir -p /mnt/nix/persist";
            };
          };
        };
      };
    };
  };

  fileSystems = lib.mkIf config.disko.enableConfig {
    "/nix".neededForBoot = true;
    "/persist" = {
      device = "/nix/persist";
      fsType = "none";
      options = [
        "bind"
        "X-mount.mkdir"
      ];
      neededForBoot = true;
    };
  };
}
