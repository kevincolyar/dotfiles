{
  description = "Example Darwin system flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nix-darwin.url = "github:LnL7/nix-darwin";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows= "nixpkgs";

    rex.url = "https://pkgs.superlogical.com/rex/nix/snapshot.tar.gz";

    # omp comes from ./omp-bin.nix (prebuilt GitHub release asset) instead of
    # github:can1357/oh-my-pi, whose omp derivation has no populated binary
    # cache and so builds rust natives + bun deps from source.
  };

  outputs = { self, nixpkgs, nix-darwin, home-manager, rex, ...}@inputs:
    let
      configuration = { pkgs, ... }: {

        # Auto upgrade nix package and the daemon service.
        # nix.package = pkgs.nix;

        # Necessary for using flakes on this system.
        nix.settings.experimental-features = "nix-command flakes";

        # Add your user in order for devenv to work
        # nix.settings.trusted-users = ["root" "${username}"];

        # Set Git commit hash for darwin-version.
        system.configurationRevision = self.rev or self.dirtyRev or null;

        # Used for backwards compatibility, please read the changelog before changing.
        # $ darwin-rebuild changelog
        system.stateVersion = 4;

        # The platform the configuration will be used on.
        # nixpkgs.hostPlatform = "aarch64-darwin";

        # Stop fseventsd emitting events for the Nix volume, so Finder doesn't
        # resync /nix/store on every store change once it has followed a
        # symlink into it. Undocumented marker; `no_log' would shadow it.
        # Takes effect after a reboot.
        # https://sandydoo.me/writing/2026-12-finder-on-macos-is-slowing-down-your-nix-builds/#the-fix
        system.activationScripts.postActivation.text = ''
          if [ ! -e /nix/.fseventsd/ignore ]; then
            mkdir -p /nix/.fseventsd
            touch /nix/.fseventsd/ignore
            echo "added /nix/.fseventsd/ignore; reboot for it to take effect" >&2
          fi
          if [ -e /nix/.fseventsd/no_log ]; then
            echo "warning: /nix/.fseventsd/no_log overrides /nix/.fseventsd/ignore" >&2
          fi
        '';
      };
    in
      {
        # Build darwin flake using:
        # $ darwin-rebuild switch --flake ~/.dotfiles/nix/.config/nix#is-kevinc
        darwinConfigurations.is-kevinc = nix-darwin.lib.darwinSystem {
          specialArgs = { inherit inputs;};

          modules = [
            configuration
            ./is-kevinc.nix
            inputs.home-manager.darwinModules.default
          ];
        };

        # darwin-rebuild switch --flake ~/.dotfiles/nix/.config/nix#mini
        darwinConfigurations.mini = nix-darwin.lib.darwinSystem {
          specialArgs = { inherit inputs;};

          modules = [
            configuration
            ./mini.nix
            inputs.home-manager.darwinModules.default
          ];
        };

        # home-manager switch --flake ~/.dotfiles/nix/.config/nix#is-kevin-ub
        homeConfigurations.is-kevinc-ub = home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.x86_64-linux;
          extraSpecialArgs = { inherit inputs; };

          modules = [
            ./is-kevinc-ub.nix
            rex.homeManagerModules.default
            ./rex.nix
          ];
        };

        homeConfigurations.kubi = home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.x86_64-linux;

          modules = [
            ./kubi.nix
            rex.homeManagerModules.default
            ./rex.nix
          ];
        };

        homeConfigurations.thinkpad = home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.x86_64-linux;

          modules = [
            ./thinkpad.nix
            rex.homeManagerModules.default
            ./rex.nix
          ];
        };

        # Expose the package set, including overlays, for convenience.
        # darwinPackages = self.darwinConfigurations.${hostname}.pkgs;
      };
}
