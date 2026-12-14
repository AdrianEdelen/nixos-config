{
  lib,
  pkgs,
  palette,
  wallpaper,
  ...
}:

let
  # Starts each app after the previous one's window appears (or 30s pass), so
  # niri places the columns in this order.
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

  # Drop-down terminal (Mod+`): a floating kitty window, so niri animates it.
  # tmux keeps the shell alive while it's closed; it closes when focus moves
  # to another window.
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
      lib.makeBinPath [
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
  home.packages = [ pkgs.tmux ];

  xdg.configFile."niri/config.kdl".text =
    builtins.replaceStrings
      [ "@accent@" "@inactive@" "@wallpaper@" "@commsStartup@" "@dropdownTerminal@" ]
      [ palette.accent palette.border "${wallpaper}" "${commsStartup}" "${dropdownTerminal}" ]
      (builtins.readFile ./config.kdl);
}
