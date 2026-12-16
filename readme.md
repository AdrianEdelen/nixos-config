# nixos-config

NixOS machines, managed as a flake: avalanche (ThinkPad T14 Gen 2i, niri desktop, unstable) and pineapple (home server VM, stable). Usage notes (commands, shortcuts, install and secrets procedures, TODO) live in a private notes vault, not here.

## Layout

| Path | Contents |
| --- | --- |
| `flake.nix` | Inputs, systems, per-host VM apps, dev shell, formatter, checks |
| `checks.nix` | Validation builds run by `nix flake check` |
| `hosts/avalanche/` | This machine only: disk layout, hardware scan, ACPI fix, boot, and its settings for the modules |
| `hosts/pineapple/` | Home server VM: disk layout, access, media share, self-update from `main` |
| `modules/` | System features, each imported by name from a host: `nix-settings.nix`, `voidmethod.nix`, `niri.nix`, `yubikey.nix`, `ssh.nix`, `ai.nix`, `notes.nix`, `media-share.nix`; `vm.nix` is added to every host |
| `home/` | home-manager for `voidmethod`: theme, shell, git, apps, VS Code, niri, bar and desktop services |
| `tests/` | NixOS VM tests, run by `nix flake check` |
| `palette.nix` | Eldritch colours, shared by the console, niri and every themed app |
| `ssh/known_hosts` | Trusted server host keys, shared by every host |
| `secrets.yaml` | sops-encrypted secrets, readable with either YubiKey or the host's SSH key |

## Working on it

| Command | Does |
| --- | --- |
| `nix develop` | Shell with nh, sops (+ YubiKey plugin), ssh-to-age, nixos-anywhere, ykman, nixfmt |
| `nix flake check` | Evaluates every system and runs `checks.nix`; CI runs it on pushes to `main` and on PRs |
| `nix fmt` | Formats every `.nix` file |
| `nix run .#<host>-vm` | Boots a host in a QEMU test VM (user `voidmethod`, password `test`) |
| `nh os switch` | On a host: build and switch to the latest commit on GitHub (`nh os switch .` for a local checkout) |
