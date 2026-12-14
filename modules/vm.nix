# Lets any host boot in QEMU for testing: `nix run .#<host>-vm`.
# Added to every host by mkHost in flake.nix. Only affects the VM build, never
# the real system. Modules with hardware- or secret-specific settings override
# them for the VM themselves (virtualisation.vmVariant).
# The VM's disk is <hostname>.qcow2 in the current folder; delete it to start fresh.
{ pkgs, ... }:

let
  # niri needs 3D. Outside NixOS, Nix's QEMU can't find the host's graphics
  # drivers, so point it at Nix's own Mesa (as nixGL does).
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
  virtualisation.vmVariant.virtualisation = {
    qemu.package = qemuGL;
    memorySize = 6144;
    cores = 4;
    diskSize = 16384;
    qemu.options = [
      "-vga none"
      "-device virtio-vga-gl,xres=1920,yres=1200"
      # grab-on-hover: Super shortcuts go to the VM, not the host desktop.
      "-display gtk,gl=on,grab-on-hover=on,zoom-to-fit=on"
    ];
  };
}
