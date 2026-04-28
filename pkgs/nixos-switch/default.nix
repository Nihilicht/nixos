{ writeShellApplication }:

writeShellApplication {
  name = "nixos-switch";
  text = ''
    ACTION="''${1:-switch}"
    if [[ "$ACTION" =~ ^(switch|boot|test|dry-activate|build|dry-build)$ ]]; then
      if [ "$#" -gt 0 ]; then
        shift
      fi
    else
      ACTION="switch"
    fi
    
    # Use the current system's hostname to determine which flake output to build
    HOST="''${HOSTNAME:-$(hostname)}"
    
    sudo nixos-rebuild "$ACTION" --flake "/etc/nixos#$HOST" "$@"
  '';
}