{ pkgs, ... }:

{
  boot = {
    # Use the systemd-boot EFI boot loader.
    loader = {
      systemd-boot.enable = true;
      efi.canTouchEfiVariables = true;
    };
    
    # Always use the latest kernel for better hardware support (especially on AMD).
    kernelPackages = pkgs.linuxPackages_latest;
    
    # Enable NTFS support for the shared Windows/Data drive.
    supportedFilesystems = [ "ntfs3" ];
  };

  time = {
    # Set the local time zone.
    timeZone = "Asia/Manila";
    # Fix dual-boot time conflicts with Windows (which expects local time).
    hardwareClockInLocalTime = true;
  };

  # The unique hostname for this machine (shared across all host configs).
  networking.hostName = "Nihilicht";

  nix = {
    settings = {
      # Enable Flakes and the new 'nix' command line tool.
      experimental-features = [ "nix-command" "flakes" ];
      # Allow the user to perform administrative Nix tasks without sudo.
      trusted-users = [ "root" "@wheel" ];
    };
  };
}
