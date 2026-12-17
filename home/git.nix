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

  #tells sops which yubikeys it can use
  xdg.configFile."sops/age/keys.txt".text = ''
    # avalanche
    AGE-PLUGIN-YUBIKEY-1UTQGXQ5ZQ9KSFVGP8HLZ49AEPXL647UTE2J7PW6ZAQ8YTHDRAM36E2YFDMCAXJ6ZERL
    AGE-PLUGIN-YUBIKEY-18HM5QQ5ZQY0PKYZ2K3K4SHRTJWZ47SK2AZM5KJ39VCTQJ8E8TEPZ9GXJK577ZVELYCN
    AGE-PLUGIN-YUBIKEY-1A27DKQVZQX8J7VG24YZ6GQS4WYQSVAHF8634CCAHHHZW2GGJ32NLMQURGNCW7VDZSUR
  '';
}
