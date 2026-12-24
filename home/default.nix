# home-manager configuration for voidmethod.
{ pkgs, ... }:

{
  imports = [
    ./theme.nix
    ./cli.nix
    ./git.nix
    ./kitty.nix
    ./vscode.nix
    ./apps.nix
    ./niri
    ./desktop
  ];

  home.stateVersion = "26.05";

  home.packages = with pkgs; [
    claude-code
    antigravity-cli # `agy`
    nixfmt
    yubikey-manager
    # Claude Agent SDK, driving the `claude` binary above. For TypeScript, pass
    # pathToClaudeCodeExecutable: "claude" (the npm package's bundled binary
    # won't run on NixOS).
    (python3.withPackages (ps: [ ps.claude-agent-sdk ]))
    nodejs
  ];
}
