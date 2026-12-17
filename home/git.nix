{
  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "Adrian";
        email = "adrian@edelen.haus";
      };
      init.defaultBranch = "main";
      pull.rebase = true;
      rebase.autoStash = true;
      push.autoSetupRemote = true;
      fetch.prune = true;
      # Fetch over HTTPS (no YubiKey touch), push over SSH.
      url."git@github.com:".pushInsteadOf = "https://github.com/";
    };
  };

  # FIDO2 resident keys: ~/.ssh only holds handles, useless without the key.
  # Fetch them once per machine per YubiKey: `cd ~/.ssh && ssh-keygen -K`.
  # ssh only asks for a touch once a server accepts a key, so offering all of
  # them costs nothing.
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings."*" = {
      IdentityFile = [
        "~/.ssh/id_ed25519_sk_avalanche"
        "~/.ssh/id_ed25519_sk_rk_avalanche" # the name `ssh-keygen -K` gives it
        "~/.ssh/id_ed25519_sk_rk_yubikey-1"
        "~/.ssh/id_ed25519_sk_rk_yubikey-2"
      ];
      IdentitiesOnly = "yes";
    };
    settings.dock = {
      HostName = "192.168.1.141";
      User = "dockeradmin";
    };
  };
}
