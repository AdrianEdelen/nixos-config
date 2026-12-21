# Declarative disk layout for pineapple (growable on Proxmox: ESP first, ext4
# root filling the rest, zram instead of a swap partition).
# device is /dev/sda under virtio-scsi.
{
  disko.devices.disk.main = {
    device = "/dev/sda";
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
