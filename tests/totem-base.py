totem.wait_for_unit("multi-user.target")

failed = totem.succeed("systemctl --failed --no-legend").strip()
assert failed == "", f"unexpected failed systemd units on boot 1:\n{failed}"

with subtest("podman runtime is ready"):
    totem.succeed("podman info >/dev/null")

with subtest("impermanence wipes / and preserves /srv/appdata + SSH host key across cold reboot"):
    assert totem.succeed("findmnt -no FSTYPE /").strip() == "tmpfs"
    totem.succeed("touch /ephemeral-canary")
    totem.succeed("mkdir -p /srv/appdata && echo ok > /srv/appdata/canary")
    key_before = totem.succeed("sha256sum /persist/etc/ssh/ssh_host_ed25519_key").strip()

    totem.shutdown()
    totem.start()
    totem.wait_for_unit("multi-user.target")

    failed = totem.succeed("systemctl --failed --no-legend").strip()
    assert failed == "", f"unexpected failed systemd units on boot 2:\n{failed}"
    totem.fail("test -e /ephemeral-canary")
    assert totem.succeed("cat /srv/appdata/canary").strip() == "ok"
    key_after = totem.succeed("sha256sum /persist/etc/ssh/ssh_host_ed25519_key").strip()
    assert key_before == key_after, f"SSH host key changed across reboot: {key_before} != {key_after}"
