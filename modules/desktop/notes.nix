# Obsidian and the notes vault: cloned once the network is up if missing; git
# inside it uses the deploy key from secrets.yaml. Obsidian's Git plugin
# (configured in the vault) does the syncing.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.custom.notes;
  vault = "${config.users.users.${cfg.user}.home}/${cfg.directory}";
  sshCommand = "${pkgs.openssh}/bin/ssh -i ${config.sops.secrets.NOTES_DEPLOY_KEY.path} -o IdentitiesOnly=yes -o IdentityAgent=none";
in
{
  options.custom.notes = {
    user = lib.mkOption {
      type = lib.types.str;
      description = "User whose home the vault lives in.";
    };

    repo = lib.mkOption {
      type = lib.types.str;
      description = "SSH URL of the vault's repo. Its deploy key (with write access) is NOTES_DEPLOY_KEY in secrets.yaml.";
    };

    directory = lib.mkOption {
      type = lib.types.str;
      default = "Documents/Obsidian/Notes";
      description = "Where the vault is cloned, relative to the user's home.";
    };
  };

  config = {
    sops.secrets.NOTES_DEPLOY_KEY.owner = cfg.user;
    virtualisation.vmVariant.systemd.services.notes-clone.wantedBy = lib.mkForce [ ];

    systemd.services.notes-clone = {
      description = "Clone the notes vault";
      wantedBy = [ "multi-user.target" ];
      wants = [ "network-online.target" ];
      after = [ "network-online.target" ];
      unitConfig.ConditionPathExists = "!${vault}/.git";
      environment.GIT_SSH_COMMAND = sshCommand;
      serviceConfig = {
        Type = "oneshot";
        User = cfg.user;
        ExecStart = "${pkgs.git}/bin/git clone -q ${cfg.repo} ${vault}";
        Restart = "on-failure";
        RestartSec = 30;
      };
    };

    home-manager.users.${cfg.user} = {
      home.packages = [ pkgs.obsidian ];

      programs.git.includes = [
        {
          condition = "gitdir:~/${cfg.directory}/";
          contents.core.sshCommand = sshCommand;
        }
      ];
    };
  };
}
