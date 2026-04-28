{ pkgs, ... }:

{
  users = {
    # Use Fish as the primary interactive shell.
    defaultUserShell = pkgs.fish;
    
    users.tsukuyomi = {
      isNormalUser = true;
      extraGroups = [ "wheel" ]; # Enable 'sudo' for the user.
    };
  };
}