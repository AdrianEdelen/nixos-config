{ inputs, pkgs, ... }:

let
  # Electron apps don't recognise niri, so they'd keep logins in a plain file.
  # This makes them use the keyring (oo7) however they're launched.
  withKeyring =
    pkg: bin:
    pkgs.symlinkJoin {
      name = "${pkg.name}-keyring";
      paths = [ pkg ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = "wrapProgram $out/bin/${bin} --add-flags --password-store=gnome-libsecret";
    };
in
{
  imports = [ inputs.zen-browser.homeModules.beta ];

  home.packages = with pkgs; [
    (withKeyring signal-desktop "signal-desktop")
    (withKeyring protonmail-desktop "proton-mail")
    (withKeyring proton-pass "proton-pass")
    (withKeyring fluxer-bin "fluxer-bin")
    (withKeyring antigravity-hub "antigravity") # Google's agent app; the editor is antigravity-ide
    proton-vpn
    pangolin-cli # VPN to home: `sudo pangolin up`
  ];

  # "beta" is Zen's regular release channel.
  programs.zen-browser = {
    enable = true;
    setAsDefaultBrowser = true;
    policies = {
      DisableAppUpdate = true;
      DisableTelemetry = true;
      DontCheckDefaultBrowser = true;
    };
  };
}
