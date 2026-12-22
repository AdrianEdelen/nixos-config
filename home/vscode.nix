{
  config,
  pkgs,
  monoFont,
  uiFont,
  ...
}:

let
  # Not in nixpkgs.
  eldritchVscode = pkgs.vscode-utils.extensionFromVscodeMarketplace {
    publisher = "Eldritch";
    name = "eldritch";
    version = "1.1.1";
    hash = "sha256-0gxiF4CUXH8xlW0wJaPRDV1foExmG0n/pOUCM7bFRl8=";
  };

  # nixd reads the flake here for NixOS and home-manager option completion.
  flakePath = "${config.home.homeDirectory}/src/nixos-config";
in
{
  # Not the FHS variant: its sandbox sets "no new privileges", which breaks
  # sudo in the integrated terminal.
  #
  # Extensions come only from this list (mutableExtensionsDir = false): with a
  # writable folder VS Code kept its own list, which drifted and dropped
  # Claude Code's extension. settings.json stays writable; the settings below
  # are merged into it on every switch.
  programs.vscode = {
    enable = true;
    package = pkgs.vscode.override { commandLineArgs = "--password-store=gnome-libsecret"; };
    mutableExtensionsDir = false;
    profiles.default = {
      mutableUserSettings = true;
      enableUpdateCheck = false;
      enableExtensionUpdateCheck = false;
      extensions = with pkgs.vscode-extensions; [
        anthropic.claude-code
        eldritchVscode
        jnoortheen.nix-ide
        pkief.material-icon-theme
        shd101wyy.markdown-preview-enhanced
      ];
      userSettings = {
        "workbench.colorTheme" = "Eldritch Dark";
        "workbench.iconTheme" = "material-icon-theme";
        "material-icon-theme.folders.associations" = {
          hosts = "cluster";
          core = "core";
          server = "server";
          desktop = "client";
        };
        "workbench.tree.indent" = 16;
        "workbench.tree.renderIndentGuides" = "always";
        "explorer.compactFolders" = false;
        "git.blame.statusBarItem.enabled" = true;
        "editor.fontFamily" = monoFont.name;
        "terminal.integrated.fontFamily" = monoFont.name;
        "terminal.integrated.fontSize" = 13;
        "editor.fontSize" = 15;
        "editor.mouseWheelZoom" = true;
        "chat.editor.fontFamily" = monoFont.name;
        "chat.fontFamily" = uiFont.name;
        "debug.console.fontFamily" = monoFont.name;
        "scm.inputFontFamily" = monoFont.name;
        "markdown.preview.fontFamily" = uiFont.name;
        "window.titleBarStyle" = "custom";
        # GTK dialogs can grow wider than the screen with long URLs.
        "window.dialogStyle" = "custom";
        "workbench.sideBar.location" = "right";

        # VS Code's own AI (Copilot); Claude Code's extension is separate.
        "chat.disableAIFeatures" = true;
        "telemetry.telemetryLevel" = "off";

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
}
