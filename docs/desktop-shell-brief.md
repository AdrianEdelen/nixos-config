# Desktop Shell Brief

Starting point for planning a custom desktop shell for **avalanche** (ThinkPad T14 Gen 2i, NixOS, niri). The plan itself should go in `docs/desktop-shell-plan.md`.

## Goal

Replace the current bar with a custom shell built on **Quickshell** (QML), shaped like this:

- **Collapsed:** a thin bar along the left edge showing the clock, workspaces and system status.
- **Expanded:** a toggle widens the bar into a panel of widgets. It **pushes windows aside** (reserves screen space, so niri re-tiles) instead of covering them. It can stay open while working.
- **Hidden:** a "zen mode" toggle removes it entirely for a full-screen, focused setup.
- **Things that come and go:** panels that slide in on a shortcut and go away again (for example notes from the side) rather than always-open windows.

## Widgets and features wanted

Mentioned so far. The plan should sort these and add what's missing for a complete shell.

- Clock, date, workspaces (niri), battery, network, Bluetooth, volume, brightness, power profile.
- **VPN status:** active NetworkManager VPN/WireGuard connection and its tunnel IP, click to connect, switch or disconnect.
- **Now playing:** MPRIS, with album art and controls.
- **Notes:** Obsidian vault (Markdown files). Showing notes in the panel is enough; embedding the Obsidian app isn't wanted.
- **Server status:** homelab or service health checks.
- **Quick terminal:** a real terminal inside the panel or attached to it (for example for Claude Code). Possible options: a QML terminal widget (such as qmltermwidget), or kitty drawn as a layer surface in the panel's space.
- Notifications with history and do-not-disturb, OSD popups for volume and brightness, clipboard history, a power menu, and a lock screen. These exist today as separate programs (see below); the plan should decide which move into the shell.

## Look

- Sharp and technical, not soft or lofi: square corners, thin 1px borders, monospace everywhere, compact. Not literal green-on-black.
- Rejected for feeling big, rounded and Apple- or Material-like: Noctalia (and its greeter) and DankMaterialShell.
- Liked: TUI-style tools (tuigreet, ly), Waybar-style bordered segments, glass (transparency with niri's blur).
- Colors: **Eldritch Abyss**, defined once in `palette.nix`. Font: IosevkaTerm Nerd Font.
- Fully featured: a nice, quality-of-life desktop, not a minimal one.

## Current state

All in `hosts/avalanche/`:

| Piece | What does it now | Where |
| --- | --- | --- |
| Bar | Waybar, thin floating top bar of bordered boxes: clock, workspaces, download speed, window title, now playing, power profile, Bluetooth, Wi-Fi, VPN, volume, brightness, battery, notification bell, power menu. Clicks open floating TUIs (nmtui, bluetui, wiremix). | `home/desktop/waybar.nix`, `home/desktop/waybar.css` |
| Notifications and control centre | swaync (`Mod+S`): MPRIS player with art, volume and brightness sliders, DND, history | `home/desktop/default.nix`, `home/desktop/swaync.css` |
| OSD popups | swayosd | `home/desktop/default.nix` |
| Lock and idle | hyprlock, hypridle (lock at 10 min, before suspend) | `home/desktop/default.nix` |
| Launcher | fuzzel (tap Super, `Mod+Space`, `Mod+D`), also used for dmenu-style menus | `home/desktop/default.nix` |
| Clipboard | cliphist (`Mod+Ctrl+V`) | `home/desktop/default.nix` |
| Drop-down terminal | kitty + tmux as a floating niri window (`` Mod+` ``) | `home/niri/` |
| Wallpaper | swaybg, image fetched by URL and hash | `home/theme.nix`, `home/niri/config.kdl` |
| Polkit agent, keyring | polkit-gnome; oo7 (Secret Service) unlocked at login | `home/desktop/default.nix`, `modules/niri.nix` |
| Login | greetd + tuigreet, console colors set to the palette | `default.nix` |
| Compositor | niri 26.04 (named workspaces `code` and `comms`, blur via `background-effect`, window rules) | `home/niri/config.kdl` |

Packages in nixpkgs at the time of writing: quickshell 0.3.2, niri 26.04, kitty 0.51.1.

## Constraints

- **niri, not Hyprland.** Many Quickshell configs target Hyprland, so workspace and window integration needs niri's IPC (`niri msg --json`, event stream). Quickshell's built-in compositor integrations should be checked for niri support.
- **Laptop battery:** prefer event-driven updates over polling, and cheap effects (niri's xray blur is cheap).
- **Declarative:** the shell's code and config live in this repo and deploy with home-manager. Settings should be in Nix or in the shell's files, not set by clicking in a GUI.
- **Keep complexity manageable:** build it up one piece at a time; the current pieces stay until each is replaced.

## Working in this repo

- Flake with `nixosConfigurations.avalanche` (the laptop) and `avalanche-vm` (the same config in a test VM, `hosts/avalanche-vm`).
- `nix flake check` validates everything (including niri's own config validator); CI runs it too.
- `nix run .#avalanche-vm` boots the laptop config in a QEMU window (log in as `voidmethod` / `test`). Work on the shell gets tried there before the laptop.
- `nix develop` (or `nix-shell`) gives the repo's tools.
- Work happens on a branch (currently `desktop-shell`); the user commits and pushes.
- Preferences: one thing at a time, explain trade-offs, don't over-engineer, ask before committing or pushing.

## Questions for the planning session

1. **Components:** what does a complete desktop shell need (bar, panels, notifications, OSD, launcher, lock, polkit, tray, …), and which of those should this shell own versus leave to separate programs?
2. **Sources:** for each component, is it built into Quickshell (MPRIS, notifications, UPower, PipeWire, Bluetooth, tray, …), adaptable from existing configs, or bespoke?
3. **Prior art:** how do existing Quickshell shells structure themselves (end-4's dots-hyprland, Caelestia, Noctalia, DankMaterialShell, Quickshell's examples)? What can be borrowed for niri?
4. **Terminal in the panel:** QML terminal widget versus kitty as a layer surface, and the trade-offs.
5. **Structure:** where the QML lives in the repo, how home-manager installs it, how palette and font get passed in from Nix, and how to test it in the VM.
6. **Build order:** what to build first so each step is usable on its own.
