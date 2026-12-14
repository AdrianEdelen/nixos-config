# nixos-config

NixOS on avalanche (ThinkPad T14 Gen 2i) with niri, managed as a flake.

## Layout

| Path | Contents |
| --- | --- |
| `flake.nix` | Inputs, the two systems, VM app, dev shell, formatter, checks |
| `hosts/avalanche/` | This machine only: disk layout, hardware scan, ACPI fix, hostname, boot |
| `modules/` | System features, each imported by name from a host: `nix-settings.nix` (Nix, nh), `voidmethod.nix` (the account), `niri.nix` (session, login screen, keyring), `yubikey.nix`, `ssh.nix`, `ai.nix` (needs `custom.localAi.backend` and `custom.localAi.models` set by the host), `vm.nix` (added to every host: `nix run .#<host>-vm`) |
| `ssh/known_hosts` | Trusted server host keys, shared by every host (`ssh-keyscan -t ed25519 <host> >> ssh/known_hosts`) |
| `checks.nix` | The validation builds run by `nix flake check` |
| `home/` | home-manager for `voidmethod`: theme, shell, git, apps, VS Code, niri, bar and desktop services |
| `palette.nix` | Eldritch colours, shared by the console, niri and every themed app |
| `secrets.yaml` | sops-encrypted secrets (see [Secrets](#secrets-sops)) |

## Command Reference

On avalanche, `programs.nh.flake` points nh at `github:AdrianEdelen/nixos-config`, and the configuration is picked by hostname. `nh` commands with no flake argument use that repo. Pass `.` to use a local checkout instead.

| Action | Command | Notes |
| --- | --- | --- |
| Apply the latest config from GitHub | `nh os switch` | Fetches the repo, shows the package diff, then builds and activates. Always fetches the latest commit (`tarball-ttl = 0`). |
| Apply a local checkout | `nh os switch .` | Run from the repo root. Includes uncommitted changes to tracked files. |
| Review changes before applying | `nh os switch --ask` | Shows the package diff and asks for confirmation before activating. |
| Test without a boot entry | `nh os test` | Activates immediately. A reboot returns to the previous generation. |
| Apply on next boot | `nh os boot` | Adds a boot entry without changing the running system. |
| Build without activating | `nh os build` | Builds and shows the package diff. |
| List generations | `nh os info` | Shows the system generations with dates. |
| Roll back | `nh os rollback` | Switches to the previous generation. Older generations can also be picked from the systemd-boot menu. |
| Deploy from another machine | `nix run nixpkgs#nixos-rebuild -- switch --flake .#avalanche --target-host voidmethod@<ip> --sudo --ask-sudo-password` | Builds locally and copies the result to avalanche over SSH. Works from a non-NixOS host with Nix installed. |
| Update all inputs | `nix flake update` | Updates the locked version of every input in `flake.nix`. |
| Update a single input | `nix flake update nixpkgs` | Updates only `nixpkgs`. Other inputs (e.g. `disko`) stay pinned. |
| Change the wallpaper | `nix store prefetch-file --name wallpaper.png <url>` | Downloads the image and prints its hash. Put the URL and hash in `home/theme.nix`, then rebuild and log out and back in. The URL must point directly at the image file. |
| Validate the flake | `nix flake check` | Evaluates both systems, validates the generated niri and keyd configs, checks formatting and compiles the ACPI tables. CI runs the same on every push to `main` and on pull requests. |
| Format | `nix fmt` | Formats every `.nix` file with nixfmt. |
| Dev shell | `nix develop` (or `nix-shell`) | nh, sops with the YubiKey plugin, ssh-to-age, nixos-anywhere, ykman, nixfmt. |
| Test in a VM | `nix run .#avalanche-vm` | Boots the laptop config in QEMU (log in as `voidmethod` / `test`). Every host gets one: `nix run .#<host>-vm`. Delete `<host>.qcow2` to start fresh. |
| Show flake outputs | `nix flake show` | Lists the systems, VM app, dev shell and checks. |
| Explore the config interactively | `nh os repl` | Opens a Nix REPL with the system configuration loaded (e.g. `config.services.openssh.enable`). |
| Search packages | `nh search <query>` | Searches nixpkgs from the terminal. |
| Set up git push (once per machine) | `cd ~/.ssh && ssh-keygen -K` | With a YubiKey plugged in; repeat for the other one. Saves the handles for the YubiKeys' resident SSH keys (useless without the key). Git then pushes to GitHub over SSH with a touch; fetches stay on HTTPS. |
| Remove old generations | `nh clean all --keep-since 14d --keep 5` | Also runs automatically every week (`programs.nh.clean`). Old boot entries are removed on the next rebuild. |

## Keyboard Shortcuts

`Mod` is the Super (Windows) key. `Mod+Shift+/` shows niri's shortcut overlay at any time.

**Apps and shell**

| Keys | Action |
| --- | --- |
| Tap `Super` alone | Launcher (keyd sends `Mod+Space`; holding Super or combining it with another key works as normal) |
| `Mod+Space` / `Mod+D` | Launcher (fuzzel) |
| `Mod+T` | Terminal (kitty) |
| `Mod+`` ` `` | Drop-down terminal (toggle); hides when you click away, and its shell (tmux) keeps running while hidden |
| `Mod+S` | Notifications and controls (swaync): now playing, volume/brightness sliders, do-not-disturb, history |
| `Mod+Ctrl+V` | Clipboard history |
| `Super+Alt+L` | Lock screen (also after 10 min idle and before suspend) |
| `Mod+Shift+E` | Quit niri (log out) |

**Windows and columns** (niri lays windows out as columns on a horizontal strip)

| Keys | Action |
| --- | --- |
| `Mod+Left` / `Mod+Right` (or `Mod+H` / `Mod+L`) | Focus column left / right |
| `Mod+Up` / `Mod+Down` (or `Mod+K` / `Mod+J`) | Focus window above / below in a column |
| `Mod+Ctrl+` arrows (or `H`/`J`/`K`/`L`) | Move column / window |
| `Mod+Home` / `Mod+End` | First / last column |
| `Mod+Q` | Close window |
| `Mod+R` / `Mod+Shift+R` | Cycle column width presets |
| `Mod+-` / `Mod+=` | Column width −/+ 10% |
| `Mod+F` | Maximize column |
| `Mod+Shift+F` | Fullscreen window |
| `Mod+C` | Center column |
| `Mod+[` / `Mod+]` | Pull window into / push out of the neighbouring column |
| `Mod+W` | Toggle tabbed column |
| `Mod+V` | Toggle floating |

**Workspaces** (stacked vertically, per monitor)

| Keys | Action |
| --- | --- |
| `Mod+1` … `Mod+9` | Go to workspace. `Mod+1` is always "code" (kitty, VS Code, Zen) and `Mod+2` "comms" (Signal, Proton Mail, Fluxer, Proton Pass, left to right; Signal is a narrow strip); their apps open there when started (opening them at login is shelved for now, see `home/niri/config.kdl`). |
| `Mod+Ctrl+1` … `Mod+Ctrl+9` | Move column to workspace |
| `Mod+Page_Up` / `Mod+Page_Down` (or `Mod+I` / `Mod+U`) | Workspace above / below |
| `Mod+Ctrl+Page_Up` / `Mod+Ctrl+Page_Down` | Move column to workspace above / below |
| `Mod+` scroll wheel | Switch workspace |
| `Mod+O` | Overview of all workspaces |

**Touchpad gestures:** three-finger swipe left/right scrolls through columns; three-finger swipe up/down switches workspaces.

**Screenshots:** `Print` (select region), `Ctrl+Print` (screen), `Alt+Print` (window). Saved to `~/Pictures/Screenshots/` and copied to the clipboard.

**Media keys:** volume, mute and brightness keys show an on-screen popup (swayosd); play/pause/next/previous control the most recently active player.

**Bar (Waybar):** click Wi-Fi, Bluetooth or volume for a floating TUI (nmtui, bluetui, wiremix); click the clock for the date; the bell opens notifications (right-click toggles do-not-disturb); the power icon opens a lock/suspend/logout/reboot/shutdown menu; scroll on brightness to change it; the VPN box shows the active VPN and its tunnel IP, click it to connect, switch or disconnect (any VPN or WireGuard connection saved in NetworkManager).

**kitty:** `Ctrl+Shift+T` new tab, `Ctrl+Shift+Enter` new split, `Ctrl+Shift+=` / `Ctrl+Shift+-` font size, `Ctrl+Shift+F1` docs.

**fish:** `→` or `Ctrl+F` accepts the grey autosuggestion, `Alt+H` opens the man page for the current command, `Alt+E` edits the command in an editor, `bind` lists every key binding. `!!` expands to the previous command.

## Local AI

Runs entirely on the laptop (`modules/ai.nix`). Ollama listens on 127.0.0.1:41434, not its default port. The host chooses the backend and models (`custom.localAi` in `hosts/avalanche/default.nix`: Vulkan on the Iris Xe); the two default models (qwen3:4b, qwen2.5-coder:3b, a few GB) download in the background after the first switch.

| Action | Command |
| --- | --- |
| Ask a question | `ai <question>` (or just `ai` for a chat session) |
| Get a shell command | `aicmd <what you want>`, then choose to run, explain or copy it |
| Ask about a file | `ai -f <file> <question>` |
| Chat in a window, with file uploads | Alpaca (set its Ollama instance to `http://127.0.0.1:41434` on first start) |
| Add a model | `ollama pull <name>` (see ollama.com/library), or add it to `custom.localAi.models` in the host to keep it declarative |
| List models / see what's loaded | `ollama list` / `ollama ps` |

## Initial Install (nixos-anywhere)

Run from another machine with Nix installed (e.g. the Bazzite-DX desktop). The target must be reachable over SSH as root or as a user with passwordless `sudo`. It can be booted into the NixOS installer ISO (log in as `nixos` and set a password with `passwd`), or it can run any existing Linux, which nixos-anywhere replaces via kexec. Kexec requires Secure Boot to be disabled.

**Warning:** disko wipes the disk set in `hosts/avalanche/disko.nix` (`/dev/nvme0n1`). Confirm the device name with `lsblk` on the target first.

1. Generate the host SSH key outside the repo. sops-nix decrypts `secrets.yaml` with this key, so it must never be committed.

   ```sh
   extra=$(mktemp -d)
   chmod 755 "$extra"
   install -d -m 755 "$extra/etc/ssh"
   ssh-keygen -t ed25519 -N "" -C "root@avalanche" -f "$extra/etc/ssh/ssh_host_ed25519_key"
   ```

   The directory passed to `--extra-files` is copied to `/` on the target, so the key lands at `/etc/ssh/ssh_host_ed25519_key`, owned by root.

2. Add the key's age recipient to `.sops.yaml` (the `&avalanche` entry), then re-encrypt the secrets. Re-encrypting needs one of the YubiKeys.

   ```sh
   nix run nixpkgs#ssh-to-age -- -i "$extra/etc/ssh/ssh_host_ed25519_key.pub"
   sops updatekeys secrets.yaml
   ```

3. Install. `--generate-hardware-config` writes the detected hardware into `hosts/avalanche/hardware-configuration.nix` before the build.

   ```sh
   nix run github:nix-community/nixos-anywhere -- --flake .#avalanche \
     --generate-hardware-config nixos-generate-config ./hosts/avalanche/hardware-configuration.nix \
     --extra-files "$extra" <user>@<target-ip>
   ```

4. Commit `hosts/avalanche/hardware-configuration.nix`, `.sops.yaml`, and `secrets.yaml`. Delete `$extra`; the key now lives only on the target.

Skip steps 1–2 if the key generated for the current `.sops.yaml` recipient still exists, and pass its directory as `--extra-files`.

## Secrets (sops)

`secrets.yaml` is encrypted for the recipients in `.sops.yaml`: both YubiKeys and avalanche's host SSH key (as an age key). Editing needs a YubiKey. The dev shell (`nix develop`) has sops and the YubiKey plugin.

**Change the login password.** `users.mutableUsers = false`, so `passwd` changes are overwritten; the password only comes from `PASSWORD_HASH`.

```sh
mkpasswd -m yescrypt                                        # prints the new $y$… hash
sops set secrets.yaml '["PASSWORD_HASH"]' '"<hash>"'        # single quotes keep the $ intact
```

Then commit, push, and `nh os switch`. The switch itself still asks for the old password; the new one applies from then on.

**If a recipient key leaks or is lost** (host key, age key, YubiKey):

1. Remove it from `.sops.yaml` (add a replacement if needed).
2. `sops updatekeys -y secrets.yaml && sops rotate -i secrets.yaml`. `updatekeys` changes who can unlock the file; `rotate` replaces the data key, which the leaked key can still recover from old copies in git history.
3. Change every secret value in the file at its source (passwords, tokens), then store the new values. Steps 1–2 only protect future versions; anything in past versions is exposed.
4. Optionally scrub git history. Once the values are changed, old copies only contain dead secrets.

## TODO

Repo cleanup (branch `cleanup`):

- [ ] Commit, merge into `main`, push; delete the `desktop-shell` branch (its work is on `cleanup`).
- [ ] After the first switch on avalanche: `sudo rm -rf /var/lib/private/open-webui`; point Alpaca at `http://127.0.0.1:41434`; delete the old `avalanche-vm.qcow2` on the desktop.

Notes and documentation:

- [ ] Obsidian vault in git, checked out on every host that imports its module.
- [ ] Explanations live in the notes, not in code comments. Notes explain what a setting does and why it's set (e.g. what `NIXOS_OZONE_WL=1` actually changes), readable on their own. Code keeps comments only where something would surprise a reader of that line. Then strip the remaining comments that just restate the code. Structure to decide (e.g. one note per module, linked from the README).

Gaps and hacky bits:

- [ ] Boot entry limit (`boot.loader.systemd-boot.configurationLimit`); `/boot` is 512 MB.
- [ ] Swap: zram.
- [ ] SSH server: reachable on every network, including CTF VPNs. Restrict it or turn it off.
- [ ] thermald.
- [ ] Replace the GNOME-styled pieces: polkit agent (polkit-gnome) and GTK theme (adw-gtk3).
- [ ] niri config and `gtk4.css`: fill placeholders with `replaceVars` (fails on a typo) instead of `replaceStrings`.
- [ ] Drop-down terminal and comms startup scripts: `writeShellApplication` (shellcheck at build).
- [ ] Hardcoded `voidmethod` in `checks.nix` and `avalanche` in VS Code's nixd settings.
- [ ] Wallpaper is fetched from a NASA URL; a fresh install fails if it disappears.

Impermanence:

- [ ] Reinstall with LUKS (disk encryption, possibly YubiKey/TPM unlock) and btrfs.
- [ ] Decide what persists (e.g. `~/.ssh`, NetworkManager connections, keyring, Ollama models).
- [ ] Test in the VM first.

Desktop:

- [ ] Desktop shell: plan in a new session (`docs/desktop-shell-brief.md`).
- [ ] Faster authentication for sudo and unlock: fingerprint (fprintd; Synaptics `06cb:00bd` reader) and/or YubiKey touch + PIN (pam_u2f).
- [ ] Interactive PAM prompts in tuigreet; YubiKey + PIN-only login (no password).
- [ ] Screenshot QoL: niri has `Print` / `Ctrl+Print` / `Alt+Print` built in; add region-to-clipboard and tune the save path.
- [ ] Rice: build on the Waybar/swaync setup (audio visualizer, more bar widgets, Eldritch theme for Zen and GTK, animations). Direction: sharper and more technical, less soft/lofi; not literal green-on-black.
- [ ] Claude Code's dedicated window doesn't show in VS Code.
- [ ] wiremix (bar volume click) misbehaved once; reproduce.

Tooling and other:

- [ ] Kali VMs for pentesting: Incus VMs from Kali's cloud image with cloud-init profiles.
- [ ] direnv in the repo (auto-load the dev shell).
- [ ] Video wallpaper (mpvpaper).
- [ ] Full system build in CI (currently evaluation and checks only).

## Planned: Automated Flake Updates

> **Status: not implemented.** This section records a planned design for future reference. None of it exists in the repo yet.

Target pipeline, running on GitHub Actions or Forgejo Actions:

1. **Scheduled update PR:** A weekly cron job runs `nix flake update` on a new branch and commits the updated `flake.lock`. The schedule leaves a 24–48 hour buffer against zero-day supply-chain compromises on `nixos-unstable`.
2. **Build and closure diff:** CI builds the system derivation (`nix build .#nixosConfigurations.avalanche.config.system.build.toplevel`) and runs `nvd diff` against the closure from `main` to produce a list of package changes.
3. **AI triage and tiered auto-merge:** An LLM step (`gemini-3.1-flash-lite` or `gemini-3.5-flash-lite`, via `run-gemini-cli` or the API) reviews the `nvd diff` output and the upstream commit titles.
   - **Auto-merge** when the CI build passes, every version bump is patch or minor, and the closure has no new packages or changed upstream `src` URLs.
   - **Hold for manual review** when a dependency is added, a `src` URL changes, or a core component (`linux`, `systemd`, `openssh`, `sudo`) changes major version. The LLM posts a summary on the PR and auto-merge is blocked.
4. **Deployment on the ThinkPad:** `flake.lock` is never modified locally. The machine only applies the state locked in the repo with `nh os switch`, which fetches from GitHub and never writes `flake.lock`.
