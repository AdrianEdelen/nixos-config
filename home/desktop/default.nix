# Everything around niri. These run as systemd user services tied to the
# niri session; the wallpaper is started by niri itself.
{
  pkgs,
  palette,
  wallpaper,
  monoFont,
  ...
}:

{
  imports = [ ./waybar.nix ];

  home.packages = with pkgs; [
    swaybg
    playerctl
    wl-clipboard
    bluetui
    wiremix
  ];

  services = {
    # Notifications and control panel (Mod+S, or the bell in the bar).
    swaync = {
      enable = true;
      settings = {
        positionX = "right";
        positionY = "top";
        control-center-margin-top = 6;
        control-center-margin-right = 8;
        control-center-margin-bottom = 6;
        control-center-width = 420;
        notification-window-width = 400;
        timeout = 6;
        timeout-low = 4;
        timeout-critical = 0;
        fit-to-screen = true;
        image-visibility = "when-available";
        widgets = [
          "title"
          "dnd"
          "mpris"
          "volume"
          "backlight"
          "notifications"
        ];
        widget-config = {
          title = {
            text = "notifications";
            clear-all-button = true;
            button-text = "clear";
          };
          dnd.text = "do not disturb";
          mpris = {
            image-size = 72;
            blur = false;
          };
          volume.label = "󰕾";
          backlight.label = "󰃠";
        };
      };
      style =
        with palette;
        ''
          @define-color bg ${bg};
          @define-color bgdark ${bgDark};
          @define-color line ${currentLine};
          @define-color border ${border};
          @define-color fg ${fg};
          @define-color dim ${fgDim};
          @define-color comment ${comment};
          @define-color accent ${accent};
          @define-color green ${green};
          @define-color red ${red};
        ''
        + builtins.readFile ./swaync.css;
    };

    # Volume/brightness popups for the media keys.
    swayosd = {
      enable = true;
      stylePath = pkgs.writeText "swayosd.css" (
        with palette;
        ''
          window#osd {
            background: alpha(${bg}, 0.92);
            border: 1px solid ${border};
            border-radius: 0;
            padding: 10px 14px;
          }
          window#osd * {
            color: ${fg};
            font-family: monospace;
          }
          window#osd progressbar,
          window#osd trough {
            min-height: 4px;
            border-radius: 0;
            background: ${border};
          }
          window#osd progress {
            background: ${accent};
            border-radius: 0;
          }
        ''
      );
    };

    # Lock after 10 min idle, screen off after 11, lock before suspend.
    hypridle = {
      enable = true;
      settings = {
        general = {
          lock_cmd = "pidof hyprlock || hyprlock";
          before_sleep_cmd = "loginctl lock-session";
          after_sleep_cmd = "niri msg action power-on-monitors";
        };
        listener = [
          {
            timeout = 600;
            on-timeout = "loginctl lock-session";
          }
          {
            timeout = 660;
            on-timeout = "niri msg action power-off-monitors";
            on-resume = "niri msg action power-on-monitors";
          }
        ];
      };
    };

    cliphist.enable = true;

    # Media keys control the most recently active player.
    playerctld.enable = true;

    polkit-gnome.enable = true;
  };

  programs = {
    # Everything locks through `loginctl lock-session`; hypridle runs hyprlock.
    hyprlock = {
      enable = true;
      settings = with palette; {
        general = {
          hide_cursor = true;
          grace = 0;
        };
        background = [
          {
            path = "${wallpaper}";
            blur_passes = 3;
            blur_size = 6;
            brightness = 0.5;
          }
        ];
        label = [
          {
            text = "$TIME";
            font_family = monoFont.name;
            font_size = 64;
            color = "rgb(${strip fg})";
            position = "0, 120";
            halign = "center";
            valign = "center";
          }
          {
            text = "cmd[update:60000] date +'%A %d %B'";
            font_family = monoFont.name;
            font_size = 14;
            color = "rgb(${strip fgDim})";
            position = "0, 50";
            halign = "center";
            valign = "center";
          }
        ];
        input-field = [
          {
            size = "320, 40";
            position = "0, -40";
            halign = "center";
            valign = "center";
            rounding = 0;
            outline_thickness = 1;
            outer_color = "rgb(${strip border})";
            inner_color = "rgba(${strip bg}e6)";
            font_color = "rgb(${strip fg})";
            check_color = "rgb(${strip accent})";
            fail_color = "rgb(${strip red})";
            font_family = monoFont.name;
            placeholder_text = "password";
            fail_text = "$FAIL";
            dots_rounding = 0;
            fade_on_empty = false;
          }
        ];
      };
    };

    # Launcher, also used for the clipboard, power and VPN menus.
    fuzzel = {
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
          background = "${strip bg}cc"; # niri blurs behind it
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
  };
}
