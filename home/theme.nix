# Colours, fonts, cursor and wallpaper, shared with the other home modules
# as the `palette`, `monoFont`, `uiFont` and `wallpaper` arguments.
{ lib, pkgs, ... }:

let
  palette = import ../palette.nix;

  # To change: `nix store prefetch-file --name wallpaper.png <url>`, then put
  # the URL and printed hash here. The fixed name avoids characters Nix
  # rejects in URLs; keep the extension matching the image type.
  wallpaper = pkgs.fetchurl {
    name = "wallpaper.png";
    url = "https://www.nasa.gov/wp-content/uploads/2026/03/a-glowing-launch-%E2%80%93-desktop-%E2%80%93-image-only.png";
    hash = "sha256-b/zgkpQKVkyxGqi3YrcwVAmJe7xV4JR8JTY93YbajHc=";
  };

  # "Mono" keeps every glyph, Nerd Font icons included, one cell wide.
  monoFont = {
    package = pkgs.nerd-fonts.iosevka-term;
    name = "IosevkaTerm Nerd Font Mono";
    size = 11;
  };

  # Same letters, icons at natural width ("Propo"): reads better in UI.
  uiFont = {
    name = "IosevkaTerm Nerd Font Propo";
    size = 10;
  };
in
{
  _module.args = {
    inherit
      palette
      wallpaper
      monoFont
      uiFont
      ;
  };

  home.packages = [ monoFont.package ];

  home.pointerCursor = {
    enable = true;
    name = "Bibata-Modern-Classic";
    package = pkgs.bibata-cursors;
    size = 24;
    gtk.enable = true;
  };

  gtk = {
    enable = true;
    # Makes GTK3 apps match libadwaita.
    theme = {
      name = "adw-gtk3-dark";
      package = pkgs.adw-gtk3;
    };
    iconTheme = {
      name = "Papirus-Dark";
      package = pkgs.papirus-icon-theme;
    };
    # Electron apps take their UI font from here.
    font = uiFont;
    # libadwaita ignores GTK themes but loads this. @name@ is filled from the
    # palette.
    gtk4.extraCss =
      let
        colors = lib.filterAttrs (_: v: builtins.isString v) palette;
      in
      builtins.replaceStrings (map (n: "@${n}@") (
        builtins.attrNames colors
      )) (builtins.attrValues colors) (builtins.readFile ./desktop/gtk4.css);
  };

  dconf.settings."org/gnome/desktop/interface" = {
    color-scheme = "prefer-dark";
    font-name = "${uiFont.name} ${toString uiFont.size}";
    monospace-font-name = "${monoFont.name} ${toString monoFont.size}";
  };

  fonts.fontconfig = {
    enable = true;
    defaultFonts.monospace = [ monoFont.name ];
    defaultFonts.sansSerif = [ uiFont.name ];
  };
}
