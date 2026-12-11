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

  # Monospace font for the terminal, bar, launcher, lock screen and VS Code.
  # Also the fontconfig monospace default. To switch, change package and name
  # (e.g. pkgs.nerd-fonts.jetbrains-mono / "JetBrainsMono Nerd Font").
  monoFont = {
    package = pkgs.nerd-fonts.iosevka-term;
    name = "IosevkaTerm Nerd Font";
    size = 11;
  };

  palette = import ./palette.nix;

  # Electron apps don't recognise niri as a desktop, so by default they keep
  # logins in a plain file instead of the keyring. This wraps an app so it always
  # uses the keyring (oo7, via the libsecret API), however it's launched.
  withKeyring = pkg: bin: pkgs.symlinkJoin {
    name = "${pkg.name}-keyring";
    paths = [ pkg ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = "wrapProgram $out/bin/${bin} --add-flags --password-store=gnome-libsecret";
  };

  # VS Code theme from the marketplace (not packaged in nixpkgs).
  eldritchVscode = pkgs.vscode-utils.extensionFromVscodeMarketplace {
    publisher = "Eldritch";
    name = "eldritch";
    version = "1.1.1";
    hash = "sha256-0gxiF4CUXH8xlW0wJaPRDV1foExmG0n/pOUCM7bFRl8=";
  };
in
{
  imports = [ ./desktop ];
  _module.args = { inherit palette wallpaper monoFont; };

  home.stateVersion = "26.05";

  home.packages = with pkgs; [
    claude-code
    monoFont.package
    (withKeyring signal-desktop "signal-desktop")
    (withKeyring protonmail-desktop "proton-mail")
    (withKeyring proton-pass "proton-pass")
    (withKeyring fluxer-bin "fluxer-bin")
  ];

  # --- Theme -----------------------------------------------------------------
  # Colors: Eldritch Abyss, defined in ./palette.nix.

  home.pointerCursor = {
    name = "Bibata-Modern-Classic";
    package = pkgs.bibata-cursors;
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
    iconTheme = {
      name = "Papirus-Dark";
      package = pkgs.papirus-icon-theme;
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
      # Glass: niri blurs the wallpaper behind kitty (window rule in config.kdl).
      background_opacity = "0.85";
    }
    # Eldritch Abyss; brights use regular Eldritch for more contrast.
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

  # VS Code. The FHS variant runs inside a normal-looking Linux filesystem, so
  # extensions installed from the marketplace that ship their own binaries
  # work on NixOS. Claude Code's extension comes from nixpkgs, already patched.
  #
  # settings.json is generated from userSettings below and is read-only:
  # change settings here, not in VS Code's settings UI.
  programs.vscode = {
    enable = true;
    package = (pkgs.vscode.override { commandLineArgs = "--password-store=gnome-libsecret"; }).fhs;
    profiles.default = {
      extensions = with pkgs.vscode-extensions; [
        anthropic.claude-code
        eldritchVscode
      ];
      userSettings = {
        # "Eldritch Dark" uses the Abyss background.
        "workbench.colorTheme" = "Eldritch Dark";
        "workbench.iconTheme" = "vs-seti";
        "editor.fontFamily" = monoFont.name;
        "terminal.integrated.fontFamily" = monoFont.name;
        # Draw dialogs inside the window instead of as GTK popups (those can
        # grow wider than the screen with long text such as URLs).
        "window.dialogStyle" = "custom";
        "workbench.sideBar.location" = "right"; # side bar and activity bar on the right
      };
    };
  };

  # Launcher (Mod+Space or a tap of Super), also used for the clipboard
  # history and power menus.
  # Drop-down terminal (Mod+` toggles it): slides down from the top, hides
  # again when it loses focus.
  xdg.configFile."kitty/quick-access-terminal.conf".text = ''
    edge top
    lines 20
    margin_left 160
    margin_right 160
    background_opacity 0.8
    hide_on_focus_loss yes
  '';

  programs.fuzzel = {
    enable = true;
    settings = with palette; {
      main = {
        font = "${monoFont.name}:size=${toString monoFont.size}";
        prompt = "'› '";
        icons-enabled = false;
        width = 50;
        lines = 12;
        horizontal-pad = 16;
        vertical-pad = 10;
        inner-pad = 6;
      };
      border = {
        width = 1;
        radius = 0;
      };
      colors = {
        background = "${strip bg}cc"; # semi-transparent; niri blurs behind it
        text = "${strip fg}ff";
        prompt = "${strip accent}ff";
        placeholder = "${strip comment}ff";
        input = "${strip fg}ff";
        match = "${strip green}ff";
        selection = "${strip currentLine}ff";
        selection-text = "${strip fg}ff";
        selection-match = "${strip brightGreen}ff";
        border = "${strip accent}ff";
      };
    };
  };

  # niri config, with palette colors and the wallpaper path filled in.
  xdg.configFile."niri/config.kdl".text =
    builtins.replaceStrings
      [ "@accent@" "@inactive@" "@wallpaper@" ]
      [ palette.accent palette.border "${wallpaper}" ]
      (builtins.readFile ./niri/config.kdl);
}
