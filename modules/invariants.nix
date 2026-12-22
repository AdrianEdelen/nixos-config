# Cross-host eval-time invariants. Included for every host via mkHost in flake.nix
# so invalid security/repeatability states fail before anything builds.
{ config, lib, ... }:

let
  ssh = config.services.openssh;
  containers = config.virtualisation.oci-containers.containers;

  hasKeyAdmin = lib.any (
    u: u.isNormalUser && (lib.elem "wheel" u.extraGroups) && u.openssh.authorizedKeys.keys != [ ]
  ) (lib.attrValues config.users.users);

  # OCI container guardrails (no-op on hosts without oci-containers).
  containerList = lib.mapAttrsToList (name: c: { inherit name c; }) containers;

  isLoopbackPort = p: lib.hasPrefix "127.0.0.1:" p || lib.hasPrefix "[::1]:" p;
  badPorts = lib.concatMap (
    { name, c }:
    map (p: "${name}: ${p}") (lib.filter (p: !isLoopbackPort p) c.ports)
  ) containerList;

  isSecretKey =
    k:
    let
      upper = lib.toUpper k;
    in
    lib.any (pat: lib.hasInfix pat upper) [
      "PASSWORD"
      "PASSWD"
      "SECRET"
      "TOKEN"
      "API_KEY"
      "APIKEY"
    ];
  badEnvKeys = lib.concatMap (
    { name, c }:
    map (k: "${name}: ${k}") (lib.filter isSecretKey (lib.attrNames c.environment))
  ) containerList;

  declaredAppdata = map (name: "/srv/appdata/${name}") (lib.attrNames (config.custom.appdata or { }));
  allowedMountRoots = declaredAppdata ++ [ "/mnt/media" ];

  # Check every writable host bind mount (source starts with '/', not ':ro').
  isUndeclaredWritableMount =
    vol:
    let
      parts = lib.splitString ":" vol;
      src = builtins.head parts;
      opts = if builtins.length parts >= 3 then lib.elemAt parts 2 else "";
      isReadOnly = lib.elem "ro" (lib.splitString "," opts);
      isHostPath = lib.hasPrefix "/" src;
      isAllowed = lib.any (root: src == root || lib.hasPrefix "${root}/" src) allowedMountRoots;
    in
    isHostPath && !isReadOnly && !isAllowed;

  badMounts = lib.concatMap (
    { name, c }:
    map (v: "${name}: ${v}") (lib.filter isUndeclaredWritableMount c.volumes)
  ) containerList;
in
{
  assertions = [
    {
      assertion = !config.users.mutableUsers;
      message = "users.mutableUsers must be false so accounts stay declarative.";
    }
    {
      assertion = config.networking.firewall.enable;
      message = "networking.firewall.enable must be true on all hosts.";
    }
    {
      assertion = !config.system.autoUpgrade.enable;
      message = "system.autoUpgrade is blocked until signed-commit deploy verification is in place.";
    }
    {
      assertion = !ssh.enable || ssh.settings.PasswordAuthentication == false;
      message = "SSH PasswordAuthentication must be false whenever sshd is enabled.";
    }
    {
      assertion = !ssh.enable || ssh.settings.KbdInteractiveAuthentication == false;
      message = "SSH KbdInteractiveAuthentication must be false whenever sshd is enabled.";
    }
    {
      assertion = !ssh.enable || ssh.settings.PermitRootLogin == "no";
      message = "SSH PermitRootLogin must be \"no\" whenever sshd is enabled.";
    }
    {
      assertion =
        !ssh.enable
        || builtins.match ".*(^|\n)[[:space:]]*[Mm][Aa][Tt][Cc][Hh][[:space:]].*" ssh.extraConfig == null;
      message = "services.openssh.extraConfig must not contain Match blocks that bypass ssh.settings invariants.";
    }
    {
      assertion = !ssh.enable || ssh.settings.PasswordAuthentication != false || hasKeyAdmin;
      message = "SSH is key-only, so at least one normal user in wheel must have authorizedKeys.";
    }
    {
      assertion =
        !config.boot.loader.systemd-boot.enable
        || config.boot.loader.systemd-boot.configurationLimit != null;
      message = "boot.loader.systemd-boot.configurationLimit must be set to bound ESP usage.";
    }
    {
      assertion = badPorts == [ ];
      message = "OCI container ports must bind 127.0.0.1 or [::1] (firewall bypass protection): ${lib.concatStringsSep ", " badPorts}";
    }
    {
      assertion = badEnvKeys == [ ];
      message = "OCI container environment contains secret-like keys (use environmentFiles + sops-nix): ${lib.concatStringsSep ", " badEnvKeys}";
    }
    {
      assertion = badMounts == [ ];
      message = "OCI container writable host mounts must be declared in custom.appdata: ${lib.concatStringsSep ", " badMounts}";
    }
  ];
}
