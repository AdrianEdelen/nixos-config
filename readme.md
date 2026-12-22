# nixos-config

Multi-host NixOS flake managing:

- **`avalanche`** (`nixos-unstable`) — ThinkPad T14 Gen 2i desktop with niri.
- **`pineapple`** (`nixos-26.05`) — Core infra / trusted server (native NixOS).
- **`totem`** (`nixos-26.05`) — Media / downloads / untrusted app server (Podman OCI).

Usage notes (commands, shortcuts, install/secrets procedures, planning) live in the private Obsidian vault, not here.

## Layout

| Path | Contents |
| --- | --- |
| `flake.nix` | Inputs, hosts (`mkHost` enforces `modules/core/*`), VM apps, dev shell, formatter, checks |
| `checks.nix` | Validation builds (`nixfmt`, `deadnix`, `statix`, `niri`, `keyd`, ACPI, server toplevels, VM tests) |
| `hosts/<name>/` | Per-host composition, hardware/ACPI, and host-specific services |
| `modules/core/` | Cross-host policy & shared plumbing (`invariants.nix`, `nix-settings.nix`, `ssh.nix`) |
| `modules/server/` | Headless server baseline (`default.nix`, `disko.nix`, `appdata.nix`, `containers.nix`, `impermanence.nix`, `installer-iso.nix`) |
| `modules/desktop/` | Workstation features (`niri.nix`, `voidmethod.nix`, `yubikey.nix`, `ai.nix`, `notes.nix`, `vm.nix`) |
| `home/` | Home Manager desktop environment for `voidmethod` |
| `tests/` | Headless `runNixOSTest` smoke/service checks |
| `palette.nix` | Eldritch colours shared by console, niri, and themed desktop apps |
| `secrets.yaml` | `sops`-encrypted secrets for `avalanche` |

## Working on it

| Command | Does |
| --- | --- |
| `nix develop` | Shell with `nh`, `sops` (+ YubiKey plugin), `ssh-to-age`, `nixos-anywhere`, `ykman`, `nixfmt`, `deadnix`, `statix`, `nix-prefetch-docker` |
| `nix flake check` | Evaluates every host and runs all checks in `checks.nix`; CI runs the same on pushes to `main` and PRs |
| `nix fmt` | Formats every `.nix` file |
| `nix run .#avalanche-vm` | Boots `avalanche` in QEMU with 3D graphics (`voidmethod` / `test`) |
| `nix run .#pineapple-vm` / `.#totem-vm` | Boots headless server VM (`Ctrl-a x` exits); SSH with YubiKey on `127.0.0.1:2222` (`pineapple`) or `:2223` (`totem`) |
| `nix build .#installer-iso` | Builds a reusable NixOS installer ISO with YubiKey SSH keys + `nixos-installer.local` mDNS |
| `nh os switch` | On a host: build and switch to the latest commit (`nh os switch .` for a local checkout) |
