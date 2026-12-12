# Desktop pieces around niri: bar (waybar.nix), notifications + control panel
# (swaync), lock screen (hyprlock), idle/suspend handling (hypridle),
# volume/brightness popups (swayosd), clipboard history (cliphist), wallpaper
# and the admin-password prompt (polkit agent). All run as systemd user
# services tied to the niri session, except the wallpaper (spawned by niri).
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
    bluetui # Bluetooth TUI (bar: click the Bluetooth icon)
    wiremix # audio mixer TUI (bar: click the volume)
  ];

  # Notifications and the control panel (Mod+S or the bell in the bar):
  # do-not-disturb, now playing with album art, volume and brightness
  # sliders, and notification history.
  services.swaync = {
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

  # Volume/brightness popups. niri's media keys call swayosd-client.
  services.swayosd = {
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

  # Lock screen. Super+Alt+L, the power menu, idle and suspend all lock
  # through `loginctl lock-session`, which hypridle turns into hyprlock.
  programs.hyprlock = {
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

  # Idle: lock after 10 min, screen off after 11. Also locks before suspend
  # (including closing the lid).
  services.hypridle = {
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

  # Clipboard history (Mod+Ctrl+V picks an entry with fuzzel).
  services.cliphist.enable = true;

  # Media keys control the most recently active player.
  services.playerctld.enable = true;

  # Password prompts for apps that need admin rights.
  services.polkit-gnome.enable = true;
}
