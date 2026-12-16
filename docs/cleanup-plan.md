# Cleanup Plan: Theme Plumbing and Smells

Working plan for the `theme-cleanup` branch. Nothing below is implemented yet; tick items off as they land. Delete this file when the branch merges (anything still open moves to the NixOS TODO note).

## 1. Colour plumbing (first commit)

Every colour already comes from `palette.nix`, but it reaches each app a different way:

| Where | How |
| --- | --- |
| `home/desktop/waybar.nix`, `home/desktop/default.nix` (swaync) | Copied, hand-written `@define-color` headers with different subsets and renamed colours (`dim` = `fgDim`, `line` = `currentLine`, `bgdark` = `bgDark`) |
| `home/theme.nix` (gtk4.css) | `@name@` placeholders via `replaceStrings`; has to filter out `strip`, a function living in the palette |
| `home/niri/default.nix` | Its own `replaceStrings`, with another alias (`@inactive@` = `border`) |
| hyprlock, fuzzel, swayosd | `strip` plus inline alpha suffixes; swayosd's CSS is inline in Nix while the others are separate files |

Plan:

- [ ] Make `palette.nix` plain data: move `strip` out (into `theme.nix`, passed along as an argument or helper).
- [ ] One helper in `theme.nix` that writes `@define-color <name> <value>;` for every palette colour, under its palette name. Use it for waybar, swaync, swayosd and gtk4.
- [ ] Move swayosd's CSS into `home/desktop/swayosd.css`, like the others.
- [ ] niri `config.kdl` (and gtk4.css if it keeps placeholders): `replaceVars` instead of `replaceStrings`, so a typo fails the build. Also on the NixOS TODO.
- [ ] Opacity as theme values instead of the current spread: 0.92 (waybar, swayosd), 0.86 (swaync), 0.85 (kitty), 0.8 (fuzzel), 0.9 (hyprlock).

Inconsistencies to fix along the way:

- [ ] niri `urgent-color "#9b0000"` (`config.kdl`): the only off-palette colour; use `red`.
- [ ] Colour 0: console uses `bg` (`modules/niri.nix`), kitty uses `border`. Pick one.

Open decisions:

- CSS names: palette names (`@fgDim`, `@currentLine`) or short aliases (`@dim`, `@line`)? Leaning palette names, so there's one vocabulary.
- niri windows have `geometry-corner-radius 4`; everything else is square and the desktop-shell brief says square. Make windows square too?

## 2. Duplicates and smells (later commits)

- [ ] `nixfmt` and `yubikey-manager` are both in `home/default.nix` and the dev shell. With direnv (below), `nixfmt` can live only in the shell; VS Code calls it by store path anyway. `ykman` probably stays global.
- [ ] `git` is in `modules/niri.nix`'s system packages: belongs elsewhere.
- [ ] `kitty --class floating-tui -e …` three times in `waybar.nix`: small helper.
- [ ] `--password-store=gnome-libsecret` in both `home/apps.nix` (`withKeyring`) and `home/vscode.nix`: share it.
- [ ] `powermenu` (`waybar.nix`) is a `writeShellScript`; make it `writeShellApplication` along with the drop-down terminal and comms scripts (NixOS TODO).
- [ ] waybar and swaync hardcode `font-size: 12px`, so they don't follow `monoFont` / `uiFont`.

Already on the NixOS TODO and still the more important items: hardcoded `voidmethod` in `checks.nix` and `avalanche` in the VS Code nixd settings, the NASA wallpaper URL, and the SSH server open on every network.

## 3. direnv

- [ ] `programs.direnv.enable` with `nix-direnv.enable` in home-manager, plus an `.envrc` (`use flake`) in this repo. Loads the dev shell on `cd`; nix-direnv keeps it as a GC root so `nh clean` doesn't drop it.

Approach for the rest of the system (from the same discussion): install what's used everywhere or needs system integration (services, drivers, udev, Steam: a NixOS module), give each project its own flake devShell + direnv, and use `nix run` / comma for one-off tools. Editor setups per task fit `programs.vscode.profiles.<name>`, not shells.

## 4. Additions

- [x] fastfetch (`home/cli.nix`): small NixOS logo, compact module list, keys and title coloured by ANSI name so they follow the palette through kitty/console. Not run at shell start; type `fastfetch`.
