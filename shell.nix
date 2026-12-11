# Lets plain `nix-shell` open the same dev shell as `nix develop`
# (devShells.default in flake.nix).
(builtins.getFlake (toString ./.)).devShells.${builtins.currentSystem}.default
