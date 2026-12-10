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

  # Fonts, used by kitty, fuzzel and fontconfig. To switch (e.g. to Iosevka),
  # change the package and name here: pkgs.nerd-fonts.iosevka / "Iosevka Nerd Font".
  monoFont = {
    package = pkgs.nerd-fonts.jetbrains-mono;
    name = "JetBrainsMono Nerd Font";
    size = 11;
  };

  # Catppuccin Mocha colors used where catppuccin/nix has no module (niri).
  # Palette: https://catppuccin.com/palette
  mocha = {
    mauve = "#cba6f7"; # accent
    surface1 = "#45475a";
  };
in
{
  home.stateVersion = "26.05";

  home.packages = with pkgs; [
    claude-code
    monoFont.package
  ];

  # --- Theme -----------------------------------------------------------------

  # Themes every supported program enabled below (kitty, fish, starship,
  # fuzzel, cursors, ...). Change flavor/accent here; per-app overrides are
  # possible, e.g. catppuccin.kitty.flavor = "latte".
  catppuccin = {
    enable = true;
    flavor = "mocha";
    accent = "mauve";
  };

  # Cursor theme from catppuccin (not covered by catppuccin.enable on its own).
  catppuccin.cursors.enable = true;
  home.pointerCursor = {
    size = 24;
    gtk.enable = true;
  };

  # GTK: dark mode everywhere. adw-gtk3 makes GTK3 apps match libadwaita (GTK4).
  gtk = {
    enable = true;
    theme = {
      name = "adw-gtk3-dark";
      package = pkgs.adw-gtk3;
    };
  };
  dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";

  fonts.fontconfig = {
    enable = true;
    defaultFonts.monospace = [ monoFont.name ];
  };

  # --- Shell -----------------------------------------------------------------

  programs.fish = {
    enable = true;
    interactiveShellInit = ''
      set -g fish_greeting # no welcome message
    '';
    shellAbbrs = {
      # `!!` expands to the previous command, as in bash.
      "!!" = {
        position = "anywhere";
        function = "last_history_item";
      };
    };
    functions.last_history_item = "echo $history[1]";
  };

  # Keep fish inside `nix develop` / `nix-shell` instead of dropping to bash.
  programs.nix-your-shell.enable = true;

  programs.starship.enable = true;

  # --- Apps ------------------------------------------------------------------

  programs.kitty = {
    enable = true;
    font = monoFont;
    settings = {
      # Ask before closing only if something is running (needs shell
      # integration, which home-manager sets up for fish).
      confirm_os_window_close = -1;
      # No kitty-drawn title bar (niri's prefer-no-csd covers most apps;
      # this makes sure for kitty).
      hide_window_decorations = "yes";
      window_padding_width = 6;
    };
  };

  # Zen browser (Firefox-based; Firefox Sync and addons.mozilla.org work).
  # From the zen-browser flake, "beta" = Zen's regular release channel.
  programs.zen-browser = {
    enable = true;
    setAsDefaultBrowser = true;
    policies = {
      DisableAppUpdate = true; # updates come from `nix flake update`
      DisableTelemetry = true;
      DontCheckDefaultBrowser = true;
    };
  };

  programs.fuzzel = {
    enable = true;
    settings.main.font = "${monoFont.name}:size=${toString monoFont.size}";
  };

  # niri config, with store paths and Catppuccin colors filled in.
  xdg.configFile."niri/config.kdl".text =
    builtins.replaceStrings
      [ "@swaybg@" "@wallpaper@" "@accent@" "@inactive@" ]
      [ "${pkgs.swaybg}/bin/swaybg" "${wallpaper}" mocha.mauve mocha.surface1 ]
      (builtins.readFile ./niri/config.kdl);
}
