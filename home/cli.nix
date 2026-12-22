{
  programs = {
    fish = {
      enable = true;
      interactiveShellInit = ''
        set -g fish_greeting
      '';
      shellAbbrs = {
        "!!" = {
          position = "anywhere";
          function = "last_history_item";
        };
        # VPN to home. It may connect straight to the house, so turn Proton on
        # first on untrusted Wi-Fi. --holepunch=false would force it through the
        # VPS, but the server then refuses the connection.
        home-on = "sudo pangolin up --override-dns=false";
        home-off = "sudo pangolin down";
      };
      functions.last_history_item = "echo $history[1]";
    };

    # Keeps fish inside `nix develop` / `nix-shell`.
    nix-your-shell.enable = true;

    starship.enable = true;

    # Colours are ANSI names, which kitty and the console map to the palette.
    fastfetch = {
      enable = true;
      settings = {
        logo = {
          source = "nixos_small";
          padding.right = 2;
        };
        display = {
          separator = "  ";
          color = {
            keys = "cyan";
            title = "green";
          };
        };
        modules = [
          "title"
          "separator"
          "os"
          "kernel"
          "uptime"
          "packages"
          "shell"
          "wm"
          "terminal"
          "cpu"
          "gpu"
          "memory"
          "disk"
          "battery"
          "localip"
        ];
      };
    };
  };
}
