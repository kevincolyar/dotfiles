{ config, pkgs, lib, inputs, ... }:

{
  nixpkgs.hostPlatform = "aarch64-darwin";

  # `pkgs.yt-dlp` needs curl-cffi, which does not link on darwin as packaged.
  nixpkgs.overlays = [ (import ./curl-cffi-darwin.nix) ];

  # Turn off nix-darwin's management of the Nix installation
  nix.enable = false;

  # List packages installed in system profile. To search by name, run:
  # $ nix-env -qaP | grep wget
  environment.systemPackages = with pkgs; [
    yt-dlp
    ffmpeg
    dvdauthor
    cloudflared
    (pkgs.callPackage ./omp-bin.nix { })
  ];

  environment = {
    # Required for emacs native compiling. Fixes 'libgccjit.so: error: error invoking gcc driver' error.
    variables = {
        LIBRARY_PATH = "/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk/usr/lib";
    };
  };

  system.primaryUser = "kevincolyar";

  users.users."kevincolyar" = {
    name = "kevincolyar";
    home = "/Users/kevincolyar";
    shell = pkgs.zsh;
  };

  # Add your user in order for devenv to work
  nix.settings.trusted-users = ["root" "kevincolyar"];

  home-manager = {
    users = {
      "kevincolyar" = {
        home.username = "kevincolyar";
        home.homeDirectory = "/Users/kevincolyar";

        imports = [
          ./home.nix
          ./keychain.nix
        ];
      };
    };
  };
  
  home-manager.backupFileExtension = "backup";

  # Create /etc/zshrc that loads the nix-darwin environment.
  programs.zsh.enable = true;  # default shell on catalina
  # programs.fish.enable = true;

  # MacOS Settings
  system.defaults.dock.appswitcher-all-displays = true;
    
  system.keyboard.enableKeyMapping = true;
  system.keyboard.remapCapsLockToControl = true;

  # Setup fonts
  fonts.packages = [
    pkgs.nerd-fonts.fira-code
  ];

  homebrew = {
    enable = true;
    onActivation = {
      autoUpdate = true;
      cleanup = "zap";
    };
    casks = [
      "adobe-creative-cloud"
      "airfoil"
      "backblaze"
      "backblaze-restore"
      "blender"
      "bambu-studio"
      "bambu-connect"
      "brave-browser"
      "carbon-copy-cloner"
      "font-fira-code-nerd-font"
      "freecad"
      "openemu"
      "proton-mail-bridge"
      "signal"
      "thunderbird"
      "vlc"
      "ghostty"
      "rustdesk"
      "visual-studio-code"
    ];
  };
}
