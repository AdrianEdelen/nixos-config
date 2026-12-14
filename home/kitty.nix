{ palette, monoFont, ... }:

{
  programs.kitty = {
    enable = true;
    font = monoFont;
    settings = {
      # Confirm closing only when something is running.
      confirm_os_window_close = -1;
      hide_window_decorations = "yes";
      window_padding_width = 6;
      # niri blurs what's behind (window rule in niri/config.kdl).
      background_opacity = "0.85";
    }
    // (with palette; {
      foreground = fg;
      background = bg;
      selection_foreground = fg;
      selection_background = selection;
      cursor = green;
      cursor_text_color = bg;
      url_color = cyan;
      active_tab_foreground = bg;
      active_tab_background = accent;
      inactive_tab_foreground = fgDim;
      inactive_tab_background = currentLine;
      tab_bar_background = bgDark;
      color0 = border;
      color8 = comment;
      color1 = red;
      color9 = brightRed;
      color2 = green;
      color10 = brightGreen;
      color3 = yellow;
      color11 = brightYellow;
      color4 = purple;
      color12 = brightPurple;
      color5 = pink;
      color13 = brightPink;
      color6 = cyan;
      color14 = brightCyan;
      color7 = fg;
      color15 = brightWhite;
    });
  };
}
