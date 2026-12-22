pineapple.wait_for_unit("multi-user.target")

failed = pineapple.succeed("systemctl --failed --no-legend").strip()
assert failed == "", f"unexpected failed systemd units:\n{failed}"

with subtest("native service pilot (gatus) responds"):
    pineapple.wait_for_unit("gatus.service")
    pineapple.wait_for_open_port(8080)
    pineapple.succeed("curl -sf http://127.0.0.1:8080/api/v1/endpoints/statuses >/dev/null")
