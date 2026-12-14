# Eldritch Abyss (https://github.com/eldritch-theme/eldritch). The bright*
# colours are regular Eldritch, for terminal brights and highlights.
# Values are "#rrggbb"; `strip` drops the '#'.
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
