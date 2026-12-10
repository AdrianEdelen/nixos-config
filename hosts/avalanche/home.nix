# home-manager configuration for voidmethod on avalanche.
{ pkgs, ... }:

let
  wallpaper = pkgs.nixos-artwork.wallpapers.nineish-dark-gray.gnomeFilePath;
in
{
  home.stateVersion = "26.05";

  home.packages = with pkgs; [
    claude-code
  ];

  # niri config, with store paths filled in for the wallpaper.
  xdg.configFile."niri/config.kdl".text =
    builtins.replaceStrings
      [ "@swaybg@" "@wallpaper@" ]
      [ "${pkgs.swaybg}/bin/swaybg" "${wallpaper}" ]
      (builtins.readFile ./niri/config.kdl);
}
