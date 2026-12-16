# VM test for ../modules/media-share.nix. Runs on whatever machine executes the build
# (workstation distrobox or CI runner): QEMU processes in the Nix sandbox,
# ephemeral disks, destroyed at the end. Never Proxmox, never real unraid.
#
# Proves: the mount survives the realistic boot order (this machine up first,
# unraid arriving minutes later), the /etc/hosts pin works without DNS, and
# the NFS UID mapping — root squashed to 99:100 today, all_squash mapping
# every UID to 99:100 once applied on unraid.
{ ... }:
{
  name = "media-share";

  nodes = {
    # Stand-in for unraid: same export semantics (root_squash now,
    # all_squash on the second export = the planned fix).
    server = { ... }: {
      services.nfs.server = {
        enable = true;
        exports = ''
          /srv/media          192.168.1.0/24(rw,sec=sys,root_squash,anonuid=99,anongid=100,no_subtree_check)
          /srv/media-squashed 192.168.1.0/24(rw,sec=sys,all_squash,anonuid=99,anongid=100,no_subtree_check)
        '';
      };
      systemd.tmpfiles.rules = [
        "d /srv/media 0777 root root -"
        "d /srv/media-squashed 0777 root root -"
      ];
      networking.firewall.enable = false;
    };

    # Stand-in for pineapple: just the module under test.
    client =
      {
        nodes,
        config,
        lib,
        ...
      }:
      {
        imports = [ ../modules/media-share.nix ];
        deadbolt.mediaShare = {
          enable = true;
          serverIp = nodes.server.networking.primaryIPAddress;
          serverName = "unraid.test";
          remotePath = "/srv/media";
          mountPoint = "/mnt/media";
        };
        # qemu-vm.nix replaces `fileSystems` wholesale (mkVMOverride), silently
        # dropping the module's mount; re-state the module's own entry at that
        # priority. Same workaround as nixpkgs' nixos/tests/nfs.
        fileSystems = lib.mkVMOverride {
          "${config.deadbolt.mediaShare.mountPoint}" = config.deadbolt.mediaShare._mount;
        };
        # Like every PUID-1000 container on dock; isNormalUser = group `users`
        # (GID 100), matching unraid's convention.
        users.users.svc = {
          uid = 1000;
          isNormalUser = true;
        };
      };
  };

  testScript = ''
    # Realistic boot order: unraid takes far longer to boot than pineapple, so
    # the client comes up with NO server and the mount must converge later.
    client.start()
    client.wait_for_unit("basic.target")

    with subtest("mount is retrying, not failed, while the server is down"):
        client.fail("mountpoint -q /mnt/media")
        # _netdev queues the mount behind network-online, so it starts as
        # `inactive`; wait for the attempt to begin, then require it to sit in
        # `activating` (mount.nfs retry loop) instead of `failed`.
        client.wait_until_succeeds(
            "test \"$(systemctl show -p ActiveState --value mnt-media.mount)\""
            " = activating",
            timeout=120,
        )

    server.start()
    server.wait_for_unit("nfs-server.service")

    with subtest("mount converges once the server appears"):
        client.wait_until_succeeds("mountpoint -q /mnt/media", timeout=180)
        client.wait_for_unit("remote-fs.target")
        opts = client.succeed("findmnt -no OPTIONS /mnt/media")
        for want in ["vers=4.1", "noatime", "hard"]:
            assert want in opts, f"expected {want} in mount options: {opts}"

    with subtest("hosts pin resolves the server without DNS"):
        client.succeed("getent hosts unraid.test")

    with subtest("root writes are squashed to 99:100 (unraid's root_squash)"):
        client.succeed("touch /mnt/media/root-file")
        got = client.succeed("stat -c %u:%g /mnt/media/root-file").strip()
        assert got == "99:100", f"root write owned by {got}, expected 99:100"

    with subtest("non-root UIDs pass through untouched (the current problem)"):
        client.succeed("su svc -c 'touch /mnt/media/svc-file'")
        got = client.succeed("stat -c %u:%g /mnt/media/svc-file").strip()
        assert got == "1000:100", f"uid-1000 write owned by {got}, expected 1000:100"

    with subtest("all_squash maps every writer to 99:100 (the planned unraid fix)"):
        client.succeed("mkdir -p /mnt/fix")
        client.succeed(
            "mount -t nfs -o nfsvers=4.1 unraid.test:/srv/media-squashed /mnt/fix"
        )
        client.succeed("su svc -c 'touch /mnt/fix/svc-file'")
        got = client.succeed("stat -c %u:%g /mnt/fix/svc-file").strip()
        assert got == "99:100", f"all_squash write owned by {got}, expected 99:100"
  '';
}
