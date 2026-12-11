# avalanche-vm: the laptop config (../avalanche) plus the changes needed to
# boot it in QEMU, to try changes before deploying them to the
# laptop. Runs on any Linux machine with Nix and KVM.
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
  # niri needs 3D acceleration. Nix's QEMU can do that, but outside NixOS it
  # can't find graphics drivers (they live in /run/opengl-driver on NixOS).
  # This wraps it to use Nix's own Mesa drivers instead, the way nixGL does, so
  # the VM gets 3D on any Linux host: NixOS or not, in a container or not.
  qemuGL = pkgs.symlinkJoin {
    name = "qemu-gl";
    paths = [ pkgs.qemu_kvm ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/qemu-system-x86_64 \
        --set __EGL_VENDOR_LIBRARY_FILENAMES ${pkgs.mesa}/share/glvnd/egl_vendor.d/50_mesa.json \
        --set LIBGL_DRIVERS_PATH ${pkgs.mesa}/lib/dri \
        --set GBM_BACKENDS_PATH ${pkgs.mesa}/lib/gbm \
        --set FONTCONFIG_FILE ${pkgs.fontconfig.out}/etc/fonts/fonts.conf
    '';
  };
in
{
  imports = [ ../avalanche ];

  networking.hostName = lib.mkForce "avalanche-vm";

  virtualisation.vmVariant = {
    virtualisation = {
      qemu.package = qemuGL;
      memorySize = 6144;
      cores = 4;
      diskSize = 16384;
      qemu.options = [
        "-vga none"
        "-device virtio-vga-gl,xres=1920,yres=1200"
        # gl=on: 3D acceleration through the host GPU (see qemuGL). Keyboard goes to the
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
