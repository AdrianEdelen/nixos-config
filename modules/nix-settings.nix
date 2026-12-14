{
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    # Re-check GitHub refs on every fetch (default caches them for 1h), so
    # `nh os switch` right after a push builds that push.
    tarball-ttl = 0;
  };

  nixpkgs.config.allowUnfree = true;

  programs.nh = {
    enable = true;
    flake = "github:AdrianEdelen/nixos-config";
    clean.enable = true;
    clean.extraArgs = "--keep-since 14d --keep 5";
  };
}
