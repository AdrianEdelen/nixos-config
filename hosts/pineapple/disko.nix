# Declarative disk layout. Consumed by disko during install and by the running
# system to derive fileSystems — so there is no hand-written
# hardware-configuration.nix mount section to drift out of sync.
#
# Layout is deliberately the opposite of VM 108's mistake. That VM is stuck at
# 30 GB inside a 64 GB disk because a swap partition sits *after* root, so root
# cannot grow into the free space without partition surgery.
#
# Here: ESP, then root filling everything else, and nothing behind it. Growing is
#   1. expand the disk in Proxmox
#   2. boot; systemd-repart / growpart extends the partition
#   3. resize2fs
# ...forever, with no layout change. Swap is zram (see default.nix), which needs no
# disk at all and is faster on a VM whose host may itself be memory-constrained.
#
# device is /dev/sda under virtio-scsi. On bare metal this becomes /dev/nvme0n1
# or similar — that one line is the entire delta for a hardware migration.
{
  disko.devices.disk.main = {
    device = "/dev/sda";
    type = "disk";
    content = {
      type = "gpt";
      partitions = {
        ESP = {
          # 512 MiB. NixOS keeps every bootable generation's kernel + initrd here,
          # so an undersized ESP fails at `nixos-rebuild` time, not install time —
          # a confusing failure to debug later. 512M holds plenty of generations.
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
            # discard propagates TRIM to the virtio-scsi device, which reaches the
            # ZFS zvol because the disk was created with discard=on + ssd=1.
            # Without this the pool never reclaims freed blocks — the exact
            # mechanism that has local-zfs at 88%.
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
