# The niri session: login screen, keyring and the system-side pieces the
# desktop needs. The desktop itself (bar, notifications, lock screen...) is in
# home/.
{
  config,
  lib,
  pkgs,
  ...
}:

let
  palette = import ../../palette.nix;
in
{
  programs = {
    niri.enable = true;
    # TEMPORARY: libinput 1.33.0's touchpad tap code hits an assertion
    # (tp->tap.nfingers_down <= tp->nfingers_down) that aborts niri when a palm
    # touch lifts back to hovering. Fixed in 1.33.1 (libinput#1396, !1574).
    # Only niri gets the newer libinput, so nothing else rebuilds. Remove once
    # nixos-unstable ships libinput >= 1.33.1.
    niri.package =
      assert lib.assertMsg (lib.versionOlder pkgs.libinput.version "1.33.1")
        "nixpkgs has libinput >= 1.33.1 now: remove the niri.package override in modules/desktop/niri.nix";
      pkgs.niri.override {
        libinput = pkgs.libinput.overrideAttrs {
          version = "1.33.1";
          src = pkgs.fetchzip {
            url = "https://gitlab.freedesktop.org/libinput/libinput/-/archive/1.33.1/libinput-1.33.1.tar.gz";
            hash = "sha256-LwAxnx+/nnWavsEXnmYxHkxHukm/wvupmS5enK2ShaA=";
          };
        };
      };
    # home-manager's dconf settings (GTK dark mode) need this.
    dconf.enable = true;
  };

  services = {
    greetd = {
      enable = true;
      useTextGreeter = true; # keeps boot messages from drawing over the greeter
      settings.default_session.command = lib.concatStringsSep " " [
        "${pkgs.tuigreet}/bin/tuigreet"
        "--sessions ${config.services.displayManager.sessionData.desktops}/share/wayland-sessions"
        "--remember --remember-session"
        "--time --time-format '%a %d %b  %H:%M'"
        "--asterisks --battery"
        "--window-padding 2"
        "--theme 'border=cyan;title=cyan;prompt=green;input=white;time=darkgray;action=darkgray;button=cyan'"
      ];
    };

    # oo7 instead of gnome-keyring (which programs.niri turns on): same Secret
    # Service API, no GNOME UI. Unlocked with the login password.
    gnome.gnome-keyring.enable = false;
    oo7.enable = true;

    # A tap of left Super sends Super+Space (the launcher). Held past 200ms or
    # combined with another key, it's a normal Super.
    keyd = {
      enable = true;
      keyboards.default = {
        ids = [ "*" ];
        settings.main.leftmeta = "overloadt2(meta, M-space, 200)";
      };
    };

    # Lets the video group set the backlight (swayosd's brightness keys).
    udev.packages = [ pkgs.swayosd ];
  };

  # The text console's 16 colours, which tuigreet draws with.
  console.colors =
    with palette;
    map strip [
      bg
      red
      green
      yellow
      purple
      pink
      cyan
      fg
      comment
      brightRed
      brightGreen
      brightYellow
      brightPurple
      brightPink
      brightCyan
      brightWhite
    ];

  security.pam.services = {
    # hyprlock checks the password through PAM.
    hyprlock = { };
    greetd.oo7.enable = true;
  };

  xdg.portal.config.niri."org.freedesktop.impl.portal.Secret" = lib.mkForce "oo7-portal";

  environment = {
    systemPackages = with pkgs; [
      git
      xwayland-satellite # niri starts it when an X11 app needs it
    ];
    # Electron apps run natively on Wayland.
    sessionVariables.NIXOS_OZONE_WL = "1";
  };
}
