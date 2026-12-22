pineapple.wait_for_unit("multi-user.target")

failed = pineapple.succeed("systemctl --failed --no-legend").strip()
assert failed == "", f"unexpected failed systemd units on boot 1:\n{failed}"

with subtest("native service pilot (gatus) responds"):
    pineapple.wait_for_unit("gatus.service")
    pineapple.wait_for_open_port(8080)
    pineapple.succeed("curl -sf http://127.0.0.1:8080/api/v1/endpoints/statuses >/dev/null")

with subtest("impermanence wipes / and preserves /srv/appdata + SSH host key across cold reboot"):
    assert pineapple.succeed("findmnt -no FSTYPE /").strip() == "tmpfs"
    pineapple.succeed("touch /ephemeral-canary")
    pineapple.succeed("mkdir -p /srv/appdata && echo ok > /srv/appdata/canary")
    key_before = pineapple.succeed("sha256sum /persist/etc/ssh/ssh_host_ed25519_key").strip()

    pineapple.shutdown()
    pineapple.start()
    pineapple.wait_for_unit("multi-user.target")

    failed = pineapple.succeed("systemctl --failed --no-legend").strip()
    assert failed == "", f"unexpected failed systemd units on boot 2:\n{failed}"
    pineapple.fail("test -e /ephemeral-canary")
    assert pineapple.succeed("cat /srv/appdata/canary").strip() == "ok"
    key_after = pineapple.succeed("sha256sum /persist/etc/ssh/ssh_host_ed25519_key").strip()
    assert key_before == key_after, f"SSH host key changed across reboot: {key_before} != {key_after}"
