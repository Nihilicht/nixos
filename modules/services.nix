{ pkgs, ... }:

{
  # Configure network connections interactively (nmcli/nmtui).
  networking = {
    networkmanager.enable = true;
    
    # Firewall settings to allow local network communication.
    firewall = {
      enable = true;
      allowedTCPPorts = [ 22 ];   # SSH access from other devices.
      # UDP 5353 is now handled automatically by services.avahi.openFirewall
    };
  };

  services = {
    # Enable mDNS (Avahi) so the machine can be reached at nihilicht.local
    # This allows you to SSH into the machine without knowing its IP address.
    avahi = {
      enable = true;
      nssmdns4 = true;    # Allows the desktop to resolve other .local names
      openFirewall = true; # Automatically opens the correct ports
      publish = {
        enable = true;
        addresses = true;
        workstation = true;
        userServices = true; # Broadcaster even more service metadata
      };
    };

    # Custom login screen using Cage (Kiosk compositor) and Quickshell.
    greetd = {
      enable = true;
      settings = {
        default_session = {
          command = "${pkgs.cage}/bin/cage -s -- sh -c '${pkgs.quickshell}/bin/quickshell -c /etc/greetd/quickshell > /tmp/quickshell.log 2>&1'";
          user = "greeter";
        };
      };
    };

    # Secure remote access configuration.
    openssh = {
      enable = true;
      settings = {
        PermitRootLogin = "no";
        PasswordAuthentication = true; # Consider changing to keys-only in the future.
        KbdInteractiveAuthentication = false;
      };
    };

    # Keep system time accurately synced.
    ntp.enable = true;
    
    # Explicitly disable X11 as we are using a Wayland-native setup (Hyprland).
    xserver.enable = false;
  };

  # Main window manager.
  programs.hyprland = {
    enable = true;
    xwayland.enable = false; # Pure Wayland setup for performance and security.
    withUWSM = true;         # Universal Wayland Session Manager for better session handling.
  };

  # Required for screen sharing, file pickers, and opening links in Wayland.
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
  };

  # Link custom greeter assets to the expected greetd path.
  environment.etc."greetd".source = ../greeter;
}
