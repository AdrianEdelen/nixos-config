# Validation builds for `nix flake check` (and CI).
{
  self,
  pkgs,
  avalanche,
  pineapple,
  pkgsStable,
}:

{
  niri-config = pkgs.runCommand "niri-config" { nativeBuildInputs = [ pkgs.niri ]; } ''
    niri validate -c ${
      avalanche.config.home-manager.users.voidmethod.xdg.configFile."niri/config.kdl".source
    }
    touch $out
  '';

  keyd-config = pkgs.runCommand "keyd-config" { nativeBuildInputs = [ pkgs.keyd ]; } ''
    keyd check ${avalanche.config.environment.etc."keyd/default.conf".source}
    touch $out
  '';

  formatting = pkgs.runCommand "formatting" { nativeBuildInputs = [ pkgs.nixfmt ]; } ''
    cd ${self}
    find . -name '*.nix' -exec nixfmt --check {} +
    touch $out
  '';

  pineapple = pineapple.config.system.build.toplevel;

  media-share = pkgsStable.testers.runNixOSTest ./tests/media-share.nix;

  gatus = pkgsStable.testers.runNixOSTest ./tests/gatus.nix;

  acpi-tables = avalanche.config.system.build.acpiOverrideTables;
}
