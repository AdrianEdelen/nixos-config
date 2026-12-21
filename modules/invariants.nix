# Cross-host eval-time invariants. Included for every host via mkHost in flake.nix
# so invalid security/repeatability states fail before anything builds.
{ config, ... }:

let
  ssh = config.services.openssh;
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
      assertion = !ssh.enable || ssh.settings.PermitRootLogin != "yes";
      message = "SSH PermitRootLogin must not be \"yes\" whenever sshd is enabled.";
    }
    {
      assertion =
        !config.boot.loader.systemd-boot.enable
        || config.boot.loader.systemd-boot.configurationLimit != null;
      message = "boot.loader.systemd-boot.configurationLimit must be set to bound ESP usage.";
    }
  ];
}
