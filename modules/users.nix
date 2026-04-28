{ pkgs, ... }:

{
  users = {
    # Use Fish as the primary interactive shell.
    defaultUserShell = pkgs.fish;
    
    users.tsukuyomi = {
      isNormalUser = true;
      extraGroups = [ "wheel" ]; # Enable 'sudo' for the user.
      packages = with pkgs; [
        tree
      ];
    };
  };

  environment = {
    # System-wide packages.
    systemPackages = with pkgs; [
       zellij           # Terminal multiplexer
       helix            # Modal text editor
       wget             # Network downloader
       home-manager     # User configuration management
       quickshell       # Used for the custom greeter
       cage             # Kiosk compositor for greeter
       kitty            # Fast, GPU-based terminal
       wl-clipboard     # Wayland clipboard utilities
       psmisc           # Helpful utilities like fuser and killall
    ];

    # Set Helix (hx) as the default editor for the terminal and system tools.
    variables = {
      EDITOR = "hx";
      VISUAL = "hx";
    };
  };

  # Using programs.<name>.enable instead of systemPackages provides 
  # better integration (shell completions, policies, etc.)
  programs = {
    git.enable = true;
    fish.enable = true;
    firefox.enable = true;
  };
}
