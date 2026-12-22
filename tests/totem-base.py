totem.wait_for_unit("multi-user.target")

failed = totem.succeed("systemctl --failed --no-legend").strip()
assert failed == "", f"unexpected failed systemd units:\n{failed}"

with subtest("podman runtime is ready"):
    totem.succeed("podman info >/dev/null")
