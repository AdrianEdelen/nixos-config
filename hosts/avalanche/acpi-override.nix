# Extra ACPI tables loaded from the initrd to work around firmware bugs.
# Requires CONFIG_ACPI_TABLE_UPGRADE (enabled in the default NixOS kernel).
{ pkgs, ... }:

let
  acpiTables =
    pkgs.runCommand "acpi-override-tables"
      {
        nativeBuildInputs = [
          pkgs.acpica-tools
          pkgs.cpio
        ];
      }
      ''
        mkdir -p kernel/firmware/acpi
        iasl -p kernel/firmware/acpi/ssdt-ddnt-stub ${./acpi/ssdt-ddnt-stub.dsl}
        find kernel | sort | cpio --quiet -H newc -o --reproducible > $out
      '';
in
{
  boot.initrd.prepend = [ "${acpiTables}" ];

  # Exposed so the flake's checks can build the tables on their own.
  system.build.acpiOverrideTables = acpiTables;
}
