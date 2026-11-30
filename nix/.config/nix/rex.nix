{ ... }:

# Requires rex.homeManagerModules.default (imported in flake.nix).
# Run `loginctl enable-linger` once so the server outlives logout.
{
  programs.rex.enable = true;
  services.rex.enable = true;

  # ~/.ssh/config is not home-manager managed; run `rex terminfo setup` once
  # for the xterm-rex SSH fallback instead.
  programs.rex.sshGuard = false;
}
