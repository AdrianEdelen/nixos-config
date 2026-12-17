{
  programs.fish = {
    enable = true;
    interactiveShellInit = ''
      set -g fish_greeting
    '';
    shellAbbrs = {
      "!!" = {
        position = "anywhere";
        function = "last_history_item";
      };
      # VPN to home. No hole punching: go through the VPS, which keeps the home
      # address private. DNS stays with Proton.
      home-on = "sudo pangolin up --holepunch=false --override-dns=false";
      home-off = "sudo pangolin down";
    };
    functions.last_history_item = "echo $history[1]";
  };

  # Keeps fish inside `nix develop` / `nix-shell`.
  programs.nix-your-shell.enable = true;

  programs.starship.enable = true;

  # Colours are ANSI names, which kitty and the console map to the palette.
  programs.fastfetch = {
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
}
