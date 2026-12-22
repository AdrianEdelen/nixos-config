# Shared growable GPT layout for Proxmox server VMs (ESP first, ext4 root
# filling the rest, zram instead of a swap partition).
# Override disko.devices.disk.main.device per host if moving to bare metal.
{ lib, ... }:

{
  disko.devices.disk.main = {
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
        root = {
          size = "100%";
          content = {
            type = "filesystem";
            format = "ext4";
            mountpoint = "/";
            mountOptions = [
              "defaults"
              "discard"
            ];
          };
        };
      };
    };
  };
}
