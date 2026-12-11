# home-manager configuration for voidmethod on avalanche.
{ pkgs, ... }:

let
  # Downloaded at build time; only the URL and hash live in the repo.
  # To change it: nix store prefetch-file --name wallpaper.png <url>
  # then paste the URL and the printed hash here.
  wallpaper = pkgs.fetchurl {
    name = "wallpaper.png"; # fixed name (Nix rejects some URL characters); keep the extension matching the image type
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
    signal-desktop
    protonmail-desktop
    proton-pass
    fluxer-bin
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

  # Desktop shell: bar, notifications, launcher (Mod+Space), control center
  # (Mod+S), lock screen (Super+Alt+L, also before suspend), volume/brightness
  # popups, wallpaper, clipboard history, idle lock. Started from niri's config.
  # These are defaults: changes made in Noctalia's settings window (Mod+Shift+,)
  # override them at runtime. The config is validated at build time.
  # Package comes from nixpkgs (binary cache); the flake provides the module.
  programs.noctalia = {
    enable = true;
    # The flake module defaults to its own, newer build, which isn't in the
    # binary cache and would compile from source. Use nixpkgs' prebuilt one.
    package = pkgs.noctalia;
    settings = {
      # Styling: compact, sharp-edged and monospace rather than big and soft.
      accessibility.ui_scale = 0.9;
      shell = {
        telemetry_enabled = false;
        polkit_agent = true; # password prompts for apps that need admin rights
        corner_radius_scale = 0.2; # 0 = square, 1 = Noctalia's default
        font_family = monoFont.name;
        circular_avatar = false;
        shadow.alpha = 0.25;
        panel = {
          transparency_mode = "soft"; # solid | soft | glass
          shadow = false;
          border_width = 1.0;
        };
        launcher.compact = true;
      };
      notification.background_opacity = 0.92;
      osd.background_opacity = 0.92;
      lockscreen = {
        transition = [ "crt" "pixel" "stripes" "wipe" ];
        edge_smoothness = 0.0;
      };
      theme = {
        mode = "dark";
        source = "builtin";
        builtin = "Catppuccin";
      };
      wallpaper = {
        enabled = true;
        default.path = "${wallpaper}";
      };
      bar.main = {
        position = "left";
        margin_ends = 10; # nearly full height (default leaves 180px each end)
        margin_edge = 6;
        thickness = 30;
        padding = 8;
        radius = 4;
        shadow = false;
        background_opacity = 0.92;
      };
      # Workspaces as plain pills (no numbers); the active one is longer.
      widget.workspaces.show_labels = false;
      idle.behavior = {
        lock = {
          enabled = true;
          timeout = 600; # lock after 10 minutes idle
          action = "lock";
        };
        screen-off = {
          enabled = true;
          timeout = 660;
          action = "screen_off";
        };
      };
    };
  };

  # VS Code. The FHS variant runs inside a normal-looking Linux filesystem, so
  # extensions installed from the marketplace that ship their own binaries
  # work on NixOS. Claude Code's extension comes from nixpkgs, already patched.
  #
  # settings.json is generated from userSettings below (plus the Catppuccin
  # theme from catppuccin/nix) and is read-only: change settings here, not in
  # VS Code's settings UI.
  programs.vscode = {
    enable = true;
    package = pkgs.vscode.fhs;
    profiles.default = {
      extensions = with pkgs.vscode-extensions; [
        anthropic.claude-code
      ];
      userSettings = {
        "editor.fontFamily" = monoFont.name;
        "terminal.integrated.fontFamily" = monoFont.name;
        # Draw dialogs inside the window instead of as GTK popups (those can
        # grow wider than the screen with long text such as URLs).
        "window.dialogStyle" = "custom";
      };
    };
  };

  programs.fuzzel = {
    enable = true;
    settings.main.font = "${monoFont.name}:size=${toString monoFont.size}";
  };

  # niri config, with Catppuccin colors filled in.
  xdg.configFile."niri/config.kdl".text =
    builtins.replaceStrings
      [ "@accent@" "@inactive@" ]
      [ mocha.mauve mocha.surface1 ]
      (builtins.readFile ./niri/config.kdl);
}
