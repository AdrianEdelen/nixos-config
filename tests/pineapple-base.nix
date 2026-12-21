# Runtime VM test for the base pineapple host.
# Runs headless in QEMU via `nix flake check` and CI.
# Reuses the host module list from flake.nix so it cannot drift from mkHost.
{ inputs, modules }:
{
  name = "pineapple-base";

  node.specialArgs = { inherit inputs; };
  # Required because hosts/pineapple sets nixpkgs.hostPlatform explicitly.
  node.pkgsReadOnly = false;

  nodes.pineapple = {
    imports = modules;
    # nixosTest provides its own ephemeral rootfs; disko only partitions real disks.
    disko.enableConfig = false;
  };

  testScript = ''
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

    with subtest("firewall is active and only sshd listens on tcp"):
        pineapple.succeed("systemctl is-active firewall.service")
        listeners = pineapple.succeed("ss -tlnH").strip().splitlines()
        for line in listeners:
            assert ":22 " in line or line.endswith(":22"), f"unexpected TCP listener: {line}"
  '';
}
