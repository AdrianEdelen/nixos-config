# Eldritch "Abyss" (the darker official variant) as the desktop palette.
# Source: https://github.com/eldritch-theme/eldritch (Abyss table) and
# eldritch.nvim's `darker` palette. The `bright*` colors are the regular
# Eldritch (Cthulhu) values, used for terminal brights and highlights.
#
# Used by kitty, fuzzel, niri, waybar, swaync, hyprlock and swayosd.
# Values are "#rrggbb"; `strip` gives "rrggbb" for apps that want no '#'.
rec {
  bg = "#171928"; # Void Black: main background
  bgDark = "#0f101a"; # darker panels
  bgHighlight = "#1e2033";
  currentLine = "#252738"; # hovered/selected rows
  surface = "#353746";
  overlay = "#474852";
  border = "#2a2e45"; # inactive borders, terminal black
  fg = "#d8e6e6"; # Pale Specter: main text
  fgDim = "#8e94b8";
  comment = "#506299"; # Forgotten Rune: muted text
  selection = "#554971";

  cyan = "#0396b3"; # Abyssal Teal: accent
  green = "#2dcc82"; # Phosphor Green: highlights
  purple = "#8b75d9"; # Shadow Violet
  pink = "#d154a1"; # Dreamrot Pink
  orange = "#d4a666"; # Amber Ichor
  yellow = "#ccd663"; # Sulfur Yellow
  red = "#cc5860"; # Crimson Omen

  brightCyan = "#04d1f9";
  brightGreen = "#37f499";
  brightPurple = "#a48cf2";
  brightPink = "#f265b5";
  brightYellow = "#f1fc79";
  brightRed = "#f16c75";
  brightWhite = "#ebfafa";

  accent = cyan;

  strip = c: builtins.substring 1 6 c;
}
