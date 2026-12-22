pineapple.wait_for_unit("multi-user.target")
pineapple.wait_for_unit("sshd.service")
pineapple.wait_for_open_port(22)

with subtest("sshd enforces key-only, non-root access"):
    # OpenSSH 10.6p2 prints CamelCase keys in `sshd -T`.
    cfg = pineapple.succeed("sshd -T")
    lines = [line.lower() for line in cfg.splitlines()]
    for want in [
        "passwordauthentication no",
        "kbdinteractiveauthentication no",
        "permitrootlogin no",
    ]:
        assert want in lines, f"expected {want!r} in sshd -T output:\n{cfg}"

with subtest("zram swap is active"):
    swaps = pineapple.succeed("cat /proc/swaps")
    assert "/dev/zram" in swaps, f"expected zram swap in /proc/swaps, got:\n{swaps}"

with subtest("firewall is active and only sshd listens on non-loopback sockets"):
    pineapple.succeed("systemctl is-active firewall.service")

    def is_loopback(local_addr: str) -> bool:
        host = local_addr.rsplit(":", 1)[0].strip("[]")
        return host.startswith("127.") or host == "::1"

    for proto, cmd in [("tcp", "ss -tlnH"), ("udp", "ss -ulnH")]:
        for line in pineapple.succeed(cmd).strip().splitlines():
            local_addr = line.split()[3]
            if is_loopback(local_addr):
                continue
            port = local_addr.rsplit(":", 1)[1]
            # Base host only allows sshd on non-loopback TCP; UDP is allowed for DHCP client.
            if proto == "tcp":
                assert port == "22", f"unexpected non-loopback TCP listener: {line}"
            else:
                assert port in ("68", "546"), f"unexpected non-loopback UDP listener: {line}"
