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
    };
    functions.last_history_item = "echo $history[1]";
  };

  # Keeps fish inside `nix develop` / `nix-shell`.
  programs.nix-your-shell.enable = true;

  programs.starship.enable = true;
}
