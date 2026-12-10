# home-manager configuration for voidmethod on avalanche.
{ pkgs, ... }:

let
  # Downloaded at build time; only the URL and hash live in the repo.
  # To change it: nix store prefetch-file --name wallpaper <url>
  # then paste the URL and the printed hash here.
  wallpaper = pkgs.fetchurl {
    name = "wallpaper"; # fixed name: Nix rejects some characters found in URLs
    url = "https://www.nasa.gov/wp-content/uploads/2026/03/a-glowing-launch-%E2%80%93-desktop-%E2%80%93-image-only.png";
    hash = "sha256-b/zgkpQKVkyxGqi3YrcwVAmJe7xV4JR8JTY93YbajHc=";
  };
in
{
  home.stateVersion = "26.05";

  home.packages = with pkgs; [
    claude-code
  ];

  programs.kitty = {
    enable = true;
    settings = {
      # Close windows without asking, even with a program running.
      confirm_os_window_close = 0;
      # No kitty-drawn title bar (niri's prefer-no-csd covers most apps;
      # this makes sure for kitty).
      hide_window_decorations = "yes";
    };
  };

  # niri config, with store paths filled in for the wallpaper.
  xdg.configFile."niri/config.kdl".text =
    builtins.replaceStrings
      [ "@swaybg@" "@wallpaper@" ]
      [ "${pkgs.swaybg}/bin/swaybg" "${wallpaper}" ]
      (builtins.readFile ./niri/config.kdl);
}
