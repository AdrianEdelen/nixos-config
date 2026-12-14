# Extra ACPI tables loaded from the initrd to work around firmware bugs
# (see the .dsl files). Needs CONFIG_ACPI_TABLE_UPGRADE, which the default
# NixOS kernel has.
{ lib, pkgs, ... }:

let
  tables =
    pkgs.runCommand "acpi-override-tables"
      {
        nativeBuildInputs = [
          pkgs.acpica-tools
          pkgs.cpio
        ];
      }
      ''
        mkdir -p kernel/firmware/acpi
        iasl -p kernel/firmware/acpi/ssdt-ddnt-stub ${./ssdt-ddnt-stub.dsl}
        find kernel | sort | cpio --quiet -H newc -o --reproducible > $out
      '';
in
{
  boot.initrd.prepend = [ "${tables}" ];
  virtualisation.vmVariant.boot.initrd.prepend = lib.mkForce [ ];

  # For the flake check that compiles the tables.
  system.build.acpiOverrideTables = tables;
}
