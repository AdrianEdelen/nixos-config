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

  # VPN status for the bar: name and tunnel IP of the active NetworkManager
  # VPN or WireGuard connection, as Waybar JSON.
  vpnStatus = pkgs.writeShellApplication {
    name = "vpn-status";
    runtimeInputs = [
      pkgs.networkmanager
      pkgs.gawk
      pkgs.jq
    ];
    text = ''
      name=$(nmcli -t -f NAME,TYPE connection show --active \
        | awk -F: '$2 == "vpn" || $2 == "wireguard" { print $1; exit }')
      if [ -z "$name" ]; then
        jq -nc '{text: "󰖂 off", class: "off", tooltip: "No VPN. Click to connect."}'
        exit 0
      fi
      ip=$(nmcli -g IP4.ADDRESS connection show id "$name" | awk -F'[/ ]' 'NR == 1 { print $1 }')
      jq -nc --arg n "$name" --arg ip "$ip" \
        '{text: "󰖂 \($n) \($ip)", class: "on", tooltip: "\($n): \($ip)\nClick to switch or disconnect."}'
    '';
  };

  # VPN picker: lists NetworkManager VPN/WireGuard connections in fuzzel and
  # toggles the chosen one, then refreshes the bar module.
  vpnMenu = pkgs.writeShellApplication {
    name = "vpn-menu";
    runtimeInputs = [
      pkgs.networkmanager
      pkgs.gawk
      pkgs.fuzzel
      pkgs.procps
      pkgs.libnotify
    ];
    text = ''
      list=$(nmcli -t -f NAME,TYPE,ACTIVE connection show \
        | awk -F: '$2 == "vpn" || $2 == "wireguard" { print ($3 == "yes" ? "● " : "○ ") $1 }')
      if [ -z "$list" ]; then
        notify-send "VPN" "No VPN connections configured in NetworkManager."
        exit 0
      fi
      choice=$(printf '%s\n' "$list" | fuzzel --dmenu --prompt 'vpn › ' --width 30) || exit 0
      name=''${choice#* }
      if [ "''${choice%% *}" = "●" ]; then
        nmcli connection down id "$name" || notify-send "VPN" "Could not disconnect $name."
      else
        nmcli connection up id "$name" || notify-send "VPN" "Could not connect $name."
      fi
      pkill -RTMIN+8 waybar || true
    '';
  };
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

      modules-left = [
        "clock"
        "niri/workspaces"
        "network#speed"
      ];
      modules-center = [ "niri/window" ];
      modules-right = [
        "mpris"
        "power-profiles-daemon"
        "bluetooth"
        "network"
        "custom/vpn"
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

      # Active VPN and its tunnel IP (the address inside the VPN, not your
      # public IP). Click to connect, switch or disconnect.
      "custom/vpn" = {
        exec = "${vpnStatus}/bin/vpn-status";
        return-type = "json";
        interval = 5;
        signal = 8;
        on-click = "${vpnMenu}/bin/vpn-menu";
      };

      pulseaudio = {
        format = "{icon} {volume}%";
        format-muted = "󰝟 muted";
        format-icons.default = [
          "󰕿"
          "󰖀"
          "󰕾"
        ];
        on-click = "kitty --class floating-tui -e wiremix";
        on-click-right = "swayosd-client --output-volume mute-toggle";
      };

      backlight = {
        format = "{icon} {percent}%";
        format-icons = [
          "󰃞"
          "󰃟"
          "󰃠"
        ];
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
        format-icons = [
          "󰂎"
          "󰁺"
          "󰁻"
          "󰁼"
          "󰁽"
          "󰁾"
          "󰁿"
          "󰂀"
          "󰂁"
          "󰂂"
          "󰁹"
        ];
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
        @define-color yellow ${yellow};
        @define-color red ${red};
        @define-color purple ${purple};
      ''
      + builtins.readFile ./waybar.css;
  };
}
