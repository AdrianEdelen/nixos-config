# NFS mount of the unraid media share. Parameterised so tests/media-share.nix
# can point it at a throwaway NFS server. Proven behaviour (mount options,
# boot-order tolerance, UID squashing) lives in that test, not in comments here.
{ config, lib, ... }:

let
  cfg = config.deadbolt.mediaShare;
in
{
  options.deadbolt.mediaShare = {
    enable = lib.mkEnableOption "the unraid media NFS mount";

    serverIp = lib.mkOption {
      type = lib.types.str;
      default = "192.168.1.41";
      description = "NFS server address, pinned in /etc/hosts so the mount never depends on DNS.";
    };

    serverName = lib.mkOption {
      type = lib.types.str;
      default = "unraid.int.deadbolt.info";
      description = "Hostname used in the mount device string.";
    };

    remotePath = lib.mkOption {
      type = lib.types.str;
      default = "/mnt/user/media";
      description = "Exported path on the NFS server.";
    };

    mountPoint = lib.mkOption {
      type = lib.types.str;
      default = "/mnt/media";
      description = "Local mount point.";
    };

    _mount = lib.mkOption {
      type = lib.types.attrs;
      internal = true;
      readOnly = true;
      description = "Computed fileSystems entry; the VM test re-states it at qemu-vm's override priority.";
    };
  };

  config = lib.mkIf cfg.enable {
    networking.hosts."${cfg.serverIp}" = [ cfg.serverName ];

    deadbolt.mediaShare._mount = {
      device = "${cfg.serverName}:${cfg.remotePath}";
      fsType = "nfs";
      options = [
        "nfsvers=4.1"
        "hard" # retry I/O forever rather than corrupt on a server blip
        "_netdev"
        "noatime"
        # unraid boots much slower than this machine: keep attempting the mount
        # for 60 min (retry= is mount.nfs's own loop, in minutes) and let the
        # unit wait that long instead of systemd's 90s default. No `nofail`:
        # the share is a hard dependency, consumers must wait for it.
        "retry=60"
        "x-systemd.mount-timeout=61min"
      ];
    };

    fileSystems."${cfg.mountPoint}" = cfg._mount;
  };
}
