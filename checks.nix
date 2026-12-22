# Validation builds for `nix flake check` (and CI).
{
  self,
  inputs,
  pkgs,
  pkgsStable,
  avalanche,
  pineapple,
  totem,
  pineappleModules,
  totemModules,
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

  deadnix = pkgs.runCommand "deadnix" { nativeBuildInputs = [ pkgs.deadnix ]; } ''
    deadnix --fail --exclude ${self}/hosts/avalanche/hardware-configuration.nix ${self}
    touch $out
  '';

  statix = pkgs.runCommand "statix" { nativeBuildInputs = [ pkgs.statix ]; } ''
    statix check --config ${self}/statix.toml ${self}
    touch $out
  '';

  acpi-tables = avalanche.config.system.build.acpiOverrideTables;

  pineapple-toplevel = pineapple.config.system.build.toplevel;

  pineapple-base = pkgsStable.testers.runNixOSTest (
    import ./tests/pineapple-base.nix {
      inherit inputs;
      modules = pineappleModules;
    }
  );

  totem-toplevel = totem.config.system.build.toplevel;

  totem-base = pkgsStable.testers.runNixOSTest (
    import ./tests/totem-base.nix {
      inherit inputs;
      modules = totemModules;
    }
  );
}
