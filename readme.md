# nixos-config

## Command Reference

| Action | Command | Notes |
| --- | --- | --- |
| Apply local config changes | `sudo nixos-rebuild switch --flake .#thinkpad` | Builds, activates, and adds a bootloader entry. |
| Test without a boot entry | `sudo nixos-rebuild test --flake .#thinkpad` | Activates immediately. A reboot returns to the previous generation. |
| Build without activating | `nixos-rebuild build --flake .#thinkpad` | Creates a `./result` symlink in the current directory. |
| Deploy from the remote repo | `sudo nixos-rebuild switch --no-write-lock-file --flake github:<user>/<repo>#thinkpad` | Builds from GitHub directly. No local clone required. |
| Preview package changes | `nvd diff /run/current-system ./result` | Lists package version changes and additions between the running system and the build. |
| Update all inputs | `nix flake update` | Updates the locked version of every input in `flake.nix`. |
| Update a single input | `nix flake update nixpkgs` | Updates only `nixpkgs`. Other inputs (e.g. `disko`) stay pinned. |
| Validate the flake | `nix flake check` | Checks syntax and evaluates outputs without a full build. |
| Show flake outputs | `nix flake show` | Lists the exposed `nixosConfigurations`, `packages`, and `devShells`. |
| Explore interactively | `nix repl`, then `:lf .` | Loads the flake with tab completion of its outputs (e.g. `nixosConfigurations.thinkpad.…`). |
| Remove old generations | `sudo nix-collect-garbage --delete-older-than 14d` | Frees `/nix/store` space. Old boot entries are removed on the next rebuild. |
| Initial bare-metal install | `sudo nix run github:nix-community/nixos-anywhere -- --flake .#thinkpad root@<ip>` | Run from another machine (e.g. the Bazzite-DX desktop). Partitions the disk with disko and installs NixOS. |

## TODO

- [ ] Investigate greetd + tuigreet as the login manager.
- [ ] Investigate interactive PAM prompts.
- [ ] Investigate YubiKey + PIN-only login (no password).

## Planned: Automated Flake Updates

> **Status: not implemented.** This section records a planned design for future reference. None of it exists in the repo yet.

Target pipeline, running on GitHub Actions or Forgejo Actions:

1. **Scheduled update PR:** A weekly cron job runs `nix flake update` on a new branch and commits the updated `flake.lock`. The schedule leaves a 24–48 hour buffer against zero-day supply-chain compromises on `nixos-unstable`.
2. **Build and closure diff:** CI builds the system derivation (`nix build .#nixosConfigurations.thinkpad.config.system.build.toplevel`) and runs `nvd diff` against the closure from `main` to produce a list of package changes.
3. **AI triage and tiered auto-merge:** An LLM step (`gemini-3.1-flash-lite` or `gemini-3.5-flash-lite`, via `run-gemini-cli` or the API) reviews the `nvd diff` output and the upstream commit titles.
   - **Auto-merge** when the CI build passes, every version bump is patch or minor, and the closure has no new packages or changed upstream `src` URLs.
   - **Hold for manual review** when a dependency is added, a `src` URL changes, or a core component (`linux`, `systemd`, `openssh`, `sudo`) changes major version. The LLM posts a summary on the PR and auto-merge is blocked.
4. **Deployment on the ThinkPad:** `flake.lock` is never modified locally. The machine only pulls and switches to the state locked in the repo (`--no-write-lock-file`).
