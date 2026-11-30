#-*- mode: sh -*-

# Read by every zsh, including non-interactive `ssh host cmd` (e.g. rex over
# ssh), which never sources .zshrc.
typeset -gU path
path=(
  $HOME/.nix-profile/bin
  /etc/profiles/per-user/$USER/bin
  /nix/var/nix/profiles/default/bin
  $path
)
