# Single source of truth for persistent application state directories.
# Declaring `custom.appdata.<name>` creates `/srv/appdata/<name>` with exact
# ownership via systemd-tmpfiles and registers it for future backups.
{ config, lib, ... }:

let
  cfg = config.custom.appdata;
in
{
  options.custom.appdata = lib.mkOption {
    default = { };
    description = "Persistent appdata directories under /srv/appdata.";
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          user = lib.mkOption {
            type = lib.types.str;
            default = "root";
          };
          group = lib.mkOption {
            type = lib.types.str;
            default = "root";
          };
          mode = lib.mkOption {
            type = lib.types.str;
            default = "0775";
          };
        };
      }
    );
  };

  config = lib.mkIf (cfg != { }) {
    systemd.tmpfiles.rules = [
      "d /srv/appdata 0755 root root -"
    ]
    ++ lib.mapAttrsToList (
      name: dir: "d /srv/appdata/${name} ${dir.mode} ${dir.user} ${dir.group} -"
    ) cfg;
  };
}
