# Waybar: a thin floating top bar, styled in ./waybar.css.
# Runs as a systemd user service started with the niri session.
{ pkgs, palette, ... }:

let
  # Power menu: lock / suspend / log out / reboot / shut down, via fuzzel.
  powermenu = pkgs.writeShellScript "powermenu" ''
    choice=$(printf 'lock\nsuspend\nlogout\nreboot\nshutdown\n' \
      | ${pkgs.fuzzel}/bin/fuzzel --dmenu --prompt 'power › ' --lines 5 --width 20)
    case "$choice" in
      lock) loginctl lock-session ;;
      suspend) systemctl suspend ;;
      logout) niri msg action quit --skip-confirmation ;;
      reboot) systemctl reboot ;;
      shutdown) systemctl poweroff ;;
    esac
  '';
in
{
  programs.waybar = {
    enable = true;
    systemd.enable = true;
    settings.main = {
      layer = "top";
      position = "top";
      height = 26;
      margin-top = 6;
      margin-left = 8;
      margin-right = 8;
      spacing = 6;

      modules-left = [ "clock" "niri/workspaces" "network#speed" ];
      modules-center = [ "niri/window" ];
      modules-right = [
        "mpris"
        "tray"
        "power-profiles-daemon"
        "bluetooth"
        "network"
        "pulseaudio"
        "backlight"
        "battery"
        "custom/notifications"
        "custom/power"
      ];

      clock = {
        format = "{:%H:%M}";
        format-alt = "{:%a %d %b  %H:%M}";
        tooltip-format = "<tt>{calendar}</tt>";
      };

      "niri/workspaces" = {
        # Named workspaces show their name, the rest their number.
        format = "{value}";
      };

      "network#speed" = {
        interval = 2;
        format = "󰇚 {bandwidthDownBytes}";
        format-disconnected = "";
        tooltip-format = "󰕒 {bandwidthUpBytes}";
      };

      "niri/window" = {
        max-length = 60;
        separate-outputs = true;
      };

      # Now playing (any MPRIS player: Zen, Spotify, mpv, ...).
      mpris = {
        format = "󰎆 {artist} - {title}";
        format-paused = "󰏤 {artist} - {title}";
        max-length = 40;
        on-click = "playerctl play-pause";
        on-scroll-up = "playerctl next";
        on-scroll-down = "playerctl previous";
      };

      tray = {
        icon-size = 14;
        spacing = 8;
      };

      power-profiles-daemon = {
        format = "{icon}";
        format-icons = {
          performance = "󰓅";
          balanced = "󰾅";
          power-saver = "󰾆";
        };
      };

      bluetooth = {
        format = "󰂯";
        format-connected = "󰂱 {device_alias}";
        format-off = "󰂲";
        format-disabled = "󰂲";
        on-click = "kitty --class floating-tui -e bluetui";
      };

      network = {
        format-wifi = "󰖩 {essid}";
        format-ethernet = "󰈀";
        format-disconnected = "󰖪";
        tooltip-format = "{ifname} {ipaddr}  {signalStrength}%";
        on-click = "kitty --class floating-tui -e nmtui";
      };

      pulseaudio = {
        format = "{icon} {volume}%";
        format-muted = "󰝟 muted";
        format-icons.default = [ "󰕿" "󰖀" "󰕾" ];
        on-click = "kitty --class floating-tui -e wiremix";
        on-click-right = "swayosd-client --output-volume mute-toggle";
      };

      backlight = {
        format = "{icon} {percent}%";
        format-icons = [ "󰃞" "󰃟" "󰃠" ];
        on-scroll-up = "swayosd-client --brightness raise";
        on-scroll-down = "swayosd-client --brightness lower";
      };

      battery = {
        states = {
          warning = 25;
          critical = 10;
        };
        format = "{icon} {capacity}%";
        format-charging = "󰂄 {capacity}%";
        format-icons = [ "󰂎" "󰁺" "󰁻" "󰁼" "󰁽" "󰁾" "󰁿" "󰂀" "󰂁" "󰂂" "󰁹" ];
      };

      # Notification bell; click opens swaync's panel (media, sliders, history).
      "custom/notifications" = {
        exec = "swaync-client -swb";
        return-type = "json";
        format = "{icon}";
        format-icons = {
          notification = "󰂞";
          none = "󰂚";
          dnd-notification = "󰂛";
          dnd-none = "󰂛";
          inhibited-notification = "󰂞";
          inhibited-none = "󰂚";
          dnd-inhibited-notification = "󰂛";
          dnd-inhibited-none = "󰂛";
        };
        on-click = "swaync-client -t -sw";
        on-click-right = "swaync-client -d -sw";
        escape = true;
        tooltip = false;
      };

      "custom/power" = {
        format = "󰐥";
        on-click = "${powermenu}";
        tooltip = false;
      };
    };

    style = with palette; ''
      @define-color bg ${bg};
      @define-color bgdark ${bgDark};
      @define-color line ${currentLine};
      @define-color border ${border};
      @define-color fg ${fg};
      @define-color dim ${fgDim};
      @define-color comment ${comment};
      @define-color accent ${accent};
      @define-color green ${green};
      @define-color yellow ${yellow};
      @define-color red ${red};
      @define-color purple ${purple};
    '' + builtins.readFile ./waybar.css;
  };
}
