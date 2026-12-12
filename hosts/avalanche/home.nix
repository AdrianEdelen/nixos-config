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
  # Also the fontconfig monospace default. The "Mono" family keeps every glyph,
  # Nerd Font icons included, exactly one cell wide; the plain "Nerd Font"
  # family draws icons 1.5-2 cells wide, which breaks alignment.
  # To switch, change package and name (e.g. pkgs.nerd-fonts.jetbrains-mono /
  # "JetBrainsMono Nerd Font Mono").
  monoFont = {
    package = pkgs.nerd-fonts.iosevka-term;
    name = "IosevkaTerm Nerd Font Mono";
    size = 11;
  };

  # UI font for GTK and Electron apps (VS Code's explorer and chat, Signal,
  # menus) and the fontconfig sans-serif default: the same Iosevka letters,
  # with icons at their natural width ("Propo"), which reads better in UI.
  uiFont = {
    name = "IosevkaTerm Nerd Font Propo";
    size = 10;
  };

  palette = import ./palette.nix;

  # Where this repo is checked out. nixd (VS Code's Nix language server)
  # reads the flake here for NixOS and home-manager option completion.
  flakePath = "/home/voidmethod/Repositories/nixos-config";

  # Electron apps don't recognise niri as a desktop, so by default they keep
  # logins in a plain file instead of the keyring. This wraps an app so it always
  # uses the keyring (oo7, via the libsecret API), however it's launched.
  withKeyring =
    pkg: bin:
    pkgs.symlinkJoin {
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

  # Starts the "comms" apps one at a time, each after the previous one's
  # window has appeared (or 30s pass), so niri places their columns in this
  # order.
  commsStartup = pkgs.writeShellScript "comms-startup" ''
    start() {
      app_id=$1; shift
      "$@" &
      for _ in $(seq 60); do
        ${pkgs.niri}/bin/niri msg -j windows \
          | ${pkgs.jq}/bin/jq -e --arg id "$app_id" 'any(.[]; .app_id == $id)' >/dev/null \
          && return
        sleep 0.5
      done
    }
    start signal signal-desktop
    start proton-mail proton-mail
    start fluxer fluxer-bin
    start proton-pass proton-pass
  '';

  # Drop-down terminal (Mod+` toggles it). An ordinary floating kitty window,
  # so it gets niri's slide-down open animation (kitty's layer-shell
  # quick-access terminal can't be animated by niri and just popped in).
  # The shell runs in tmux, so hiding (closing) the window keeps its state.
  # It hides again when focus moves to another window.
  dropdownTmuxConf = pkgs.writeText "dropdown-tmux.conf" ''
    set -g status off
    set -g mouse on
    set -g escape-time 0
    set -g history-limit 50000
    set -g default-terminal "tmux-256color"
    set -as terminal-features ",xterm-kitty:RGB"
  '';
  dropdownTerminal = pkgs.writeShellScript "dropdown-terminal" ''
    PATH=${
      pkgs.lib.makeBinPath [
        pkgs.niri
        pkgs.jq
        pkgs.coreutils
      ]
    }:$PATH
    dropdown_id() {
      niri msg -j windows | jq -r 'first(.[] | select(.app_id == "dropdown-term") | .id) // empty'
    }
    id=$(dropdown_id)
    focused=$(niri msg -j focused-window | jq -r '.id? // empty')

    if [ -n "$id" ]; then
      niri msg action close-window --id "$id"
      # Focused: that was the toggle. Elsewhere: reopen it here.
      [ "$id" = "$focused" ] && exit 0
      sleep 0.2
    fi

    kitty --class dropdown-term \
      -e ${pkgs.tmux}/bin/tmux -L dropdown -f ${dropdownTmuxConf} new-session -A -s main &

    # Close it once focus moves to any other window.
    armed=
    niri msg -j event-stream \
      | jq --unbuffered -r 'select(.WindowFocusChanged) | .WindowFocusChanged.id // "none"' \
      | while read -r fid; do
          id=$(dropdown_id)
          if [ -z "$id" ]; then
            [ -n "$armed" ] && exit 0 # closed some other way
            continue                  # not open yet
          fi
          if [ "$fid" = "$id" ]; then
            armed=1
          elif [ -n "$armed" ]; then
            niri msg action close-window --id "$id"
            exit 0
          fi
        done
  '';
in
{
  imports = [ ./desktop ];
  _module.args = {
    inherit
      palette
      wallpaper
      monoFont
      uiFont
      ;
  };

  home.stateVersion = "26.05";

  home.packages = with pkgs; [
    claude-code
    monoFont.package
    (withKeyring signal-desktop "signal-desktop")
    (withKeyring protonmail-desktop "proton-mail")
    (withKeyring proton-pass "proton-pass")
    (withKeyring fluxer-bin "fluxer-bin")
    tmux # keeps the drop-down terminal's shell alive while it's hidden
    nixfmt # format .nix files: `nixfmt file.nix`; `nix fmt` in this repo formats all
    yubikey-manager # `ykman`: YubiKey settings (FIDO2 PIN, OATH, PIV, ...)

    # Claude Agent SDK. The Python package from nixpkgs drives the `claude`
    # binary above (claude-code) instead of a bundled copy. TypeScript projects
    # install @anthropic-ai/claude-agent-sdk with npm; its bundled binary won't
    # run on NixOS, so pass pathToClaudeCodeExecutable: "claude" in the options
    # to use this one.
    (python3.withPackages (ps: [ ps.claude-agent-sdk ]))
    nodejs
  ];

  # --- Theme -----------------------------------------------------------------
  # Colors: Eldritch Abyss, defined in ./palette.nix.

  home.pointerCursor = {
    enable = true;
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
    # Electron apps (VS Code, Signal, Proton) take their UI font from here.
    font = uiFont;
    # libadwaita (GTK4) apps such as Alpaca: palette colors and a compact,
    # square layout (./desktop/gtk4.css, with @name@ filled from the palette).
    gtk4.extraCss =
      let
        colors = pkgs.lib.filterAttrs (_: v: builtins.isString v) palette;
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

  # --- Shell -----------------------------------------------------------------

  # Terminal client for the local models (Ollama, see ai.nix).
  programs.aichat = {
    enable = true;
    settings = {
      model = "ollama:qwen3:4b";
      clients = [
        {
          type = "openai-compatible";
          name = "ollama";
          api_base = "http://127.0.0.1:41434/v1"; # port set in ai.nix
          models = [
            { name = "qwen3:4b"; }
            { name = "qwen2.5-coder:3b"; }
          ];
        }
      ];
    };
  };

  programs.fish = {
    enable = true;
    interactiveShellInit = ''
      set -g fish_greeting # no welcome message
    '';
    shellAbbrs = {
      # Local AI (see ai.nix): `ai <question>`, or `aicmd <what you want>` to
      # get a shell command and choose to run, explain or copy it.
      ai = "aichat";
      aicmd = "aichat -m ollama:qwen2.5-coder:3b -e";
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

  # --- Git and SSH -----------------------------------------------------------

  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "Adrian";
        email = "adrian@edelen.haus";
      };
      init.defaultBranch = "main";
      # Pull rebases local commits on top (no merge commits when another
      # machine pushed first); autostash lets it run with uncommitted changes.
      pull.rebase = true;
      rebase.autoStash = true;
      push.autoSetupRemote = true;
      fetch.prune = true;
      # Fetch from GitHub over HTTPS (public repos need no key, so pulls and
      # Nix fetches don't ask for a YubiKey touch); push over SSH, which uses
      # the YubiKey. Existing https:// remotes work unchanged.
      url."git@github.com:".pushInsteadOf = "https://github.com/";
    };
  };

  # SSH with the FIDO2 keys on the YubiKeys (the ed25519-sk keys in
  # authorized_keys in default.nix). They are resident keys: the private part
  # never leaves the YubiKey, and ~/.ssh only holds a handle that is useless
  # without it. Fetch the handles once per machine, with a YubiKey plugged in:
  #   cd ~/.ssh && ssh-keygen -K
  # (run once per YubiKey). ssh offers whichever key is plugged in.
  #
  # Keys are offered in this order for every host: this laptop's built-in
  # key first, then the YubiKeys as backups. The file names aren't ones ssh
  # tries on its own, so each key has to be listed here. ssh only asks for a
  # touch once a server accepts a key, so offering keys a server doesn't
  # know costs nothing.
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings."*" = {
      IdentityFile = [
        "~/.ssh/id_ed25519_sk_avalanche"
        "~/.ssh/id_ed25519_sk_rk_yubikey-1"
        "~/.ssh/id_ed25519_sk_rk_yubikey-2"
      ];
      IdentitiesOnly = "yes";
    };
  };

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

  # VS Code. The plain (non-FHS) package: the FHS variant runs inside a
  # bubblewrap sandbox that sets "no new privileges" on everything it starts,
  # so `sudo` (and `nh os switch`) failed in its terminal.
  #
  # Extensions come only from this list: from nixpkgs (pkgs.vscode-extensions)
  # or built with vscode-utils like eldritchVscode. The extensions folder is
  # read-only (mutableExtensionsDir = false), so VS Code can't drop or replace
  # them; with a writable folder it kept its own extension list, which went out
  # of date and marked Claude Code's extension as removed. Marketplace
  # extensions that ship their own binaries wouldn't run on NixOS anyway.
  # Claude Code's extension comes from nixpkgs, already patched.
  #
  # settings.json is a normal, writable file: the settings below are merged
  # into it on every switch (they win over changes made in VS Code), and
  # anything else set from VS Code's settings UI stays.
  programs.vscode = {
    enable = true;
    package = pkgs.vscode.override { commandLineArgs = "--password-store=gnome-libsecret"; };
    mutableExtensionsDir = false;
    profiles.default = {
      mutableUserSettings = true;
      # Updates come from `nix flake update`, not from VS Code.
      enableUpdateCheck = false;
      enableExtensionUpdateCheck = false;
      extensions = with pkgs.vscode-extensions; [
        anthropic.claude-code
        eldritchVscode
        jnoortheen.nix-ide
        shd101wyy.markdown-preview-enhanced
      ];
      userSettings = {
        # "Eldritch Dark" uses the Abyss background.
        "workbench.colorTheme" = "Eldritch Dark";
        "workbench.iconTheme" = "vs-seti";
        "editor.fontFamily" = monoFont.name;
        "terminal.integrated.fontFamily" = monoFont.name;
        "terminal.integrated.fontSize" = 13;
        "editor.fontSize" = 15;
        # Ctrl+scroll in an editor zooms only the code text, not the window.
        "editor.mouseWheelZoom" = true;
        # Monospace in the other text areas that have their own font setting.
        # The workbench itself (explorer, tabs, menus) uses the GTK UI font.
        "chat.editor.fontFamily" = monoFont.name;
        "chat.fontFamily" = uiFont.name;
        "debug.console.fontFamily" = monoFont.name;
        "scm.inputFontFamily" = monoFont.name;
        "markdown.preview.fontFamily" = uiFont.name;
        # Keep the window title bar in the theme instead of GTK's.
        "window.titleBarStyle" = "custom";
        # Draw dialogs inside the window instead of as GTK popups (those can
        # grow wider than the screen with long text such as URLs).
        "window.dialogStyle" = "custom";
        "workbench.sideBar.location" = "right"; # side bar and activity bar on the right

        # Turn off VS Code's built-in AI (Copilot chat and its own "Claude"
        # agent, which needs a GitHub Copilot sign-in and only showed
        # "Authentication is required"). Claude Code's extension is separate
        # and keeps working: its panel is the Claude icon / Ctrl+Esc.
        "chat.disableAIFeatures" = true;
        "telemetry.telemetryLevel" = "off";

        # Editing.
        "editor.renderWhitespace" = "trailing";
        "editor.bracketPairColorization.enabled" = true;
        "editor.guides.bracketPairs" = "active";
        "editor.stickyScroll.enabled" = true;
        "files.trimTrailingWhitespace" = true;
        "files.insertFinalNewline" = true;
        "workbench.startupEditor" = "none";
        "explorer.confirmDragAndDrop" = false;
        "git.autofetch" = true;
        "git.confirmSync" = false;

        # Nix: nixd for completion, go-to-definition and errors, nixfmt to
        # format. nixd reads this repo's flake, so option names and docs
        # for NixOS and home-manager complete too.
        "nix.enableLanguageServer" = true;
        "nix.serverPath" = "${pkgs.nixd}/bin/nixd";
        "nix.serverSettings".nixd = {
          formatting.command = [ "${pkgs.nixfmt}/bin/nixfmt" ];
          options = {
            nixos.expr = ''(builtins.getFlake "${flakePath}").nixosConfigurations.avalanche.options'';
            home-manager.expr = ''(builtins.getFlake "${flakePath}").nixosConfigurations.avalanche.options.home-manager.users.type.getSubOptions []'';
          };
        };
        "[nix]" = {
          "editor.tabSize" = 2;
          "editor.formatOnSave" = true;
        };
      };
    };
  };

  # Launcher (Mod+Space or a tap of Super), also used for the clipboard
  # history and power menus.
  # Drop-down terminal: see dropdownTerminal above and the "dropdown-term"
  # window rule in niri/config.kdl.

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
      [ "@accent@" "@inactive@" "@wallpaper@" "@commsStartup@" "@dropdownTerminal@" ]
      [ palette.accent palette.border "${wallpaper}" "${commsStartup}" "${dropdownTerminal}" ]
      (builtins.readFile ./niri/config.kdl);
}
