# avalanche-vm: the laptop config (../avalanche) plus the changes needed to
# boot it in QEMU on the desktop, to try changes before deploying them to the
# laptop. Needs the host's QEMU (see hostQemu).
#
#   nix run .#avalanche-vm
#
# Log in as voidmethod with password "test". Differences from the laptop:
# no secrets (the VM can't decrypt them without the laptop's host key), no
# ACPI patch (it's for the T14's firmware), no laptop hardware, and a
# throwaway disk (avalanche-vm.qcow2 in the folder you ran it from; delete it
# to start fresh).
{ lib, pkgs, ... }:

let
  # niri needs 3D acceleration, which Nix's QEMU can't provide on a non-NixOS
  # host (it can't find the host's graphics drivers). So the VM runs with the
  # host's own QEMU from /usr/bin (the Fedora desktop has one with GL);
  # qemu-img still comes from Nix.
  hostQemu = pkgs.runCommand "host-qemu" { } ''
    mkdir -p $out/bin
    cat > $out/bin/qemu-system-x86_64 <<EOF
    #!${pkgs.runtimeShell}
    if [ ! -x /usr/bin/qemu-system-x86_64 ]; then
      echo "avalanche-vm: /usr/bin/qemu-system-x86_64 not found." >&2
      echo "Run this from a terminal on the desktop itself, not inside a container." >&2
      exit 1
    fi
    exec /usr/bin/qemu-system-x86_64 "\$@"
    EOF
    chmod +x $out/bin/qemu-system-x86_64
    ln -s ${pkgs.qemu_kvm}/bin/qemu-img $out/bin/qemu-img
  '';
in
{
  imports = [ ../avalanche ];

  networking.hostName = lib.mkForce "avalanche-vm";

  virtualisation.vmVariant = {
    virtualisation = {
      qemu.package = hostQemu;
      memorySize = 6144;
      cores = 4;
      diskSize = 16384;
      qemu.options = [
        "-vga none"
        "-device virtio-vga-gl,xres=1920,yres=1200"
        # gl=on: 3D acceleration through the host GPU. Keyboard goes to the
        # VM while the mouse is over its window, so Super shortcuts reach
        # niri instead of the host desktop.
        "-display gtk,gl=on,grab-on-hover=on,zoom-to-fit=on"
      ];
    };

    # Secrets fail to decrypt at boot (harmless); the user gets a test password.
    users.users.voidmethod = {
      hashedPasswordFile = lib.mkForce null;
      password = "test";
    };

    boot.initrd.prepend = lib.mkForce [ ];
  };
}
