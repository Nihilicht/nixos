{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs, ...}: 
  let
    # This is the single source of truth for your architecture.
    system = "x86_64-linux";
  in {
    # Export 'system' so Home Manager can inherit it.
    inherit system;

    nixosConfigurations.desktop = nixpkgs.lib.nixosSystem {
      inherit system;
      modules = [
        ./hosts/desktop
        ({ ... }: {
          nix.registry.nixpkgs.flake = nixpkgs;
        })
      ];
    };
  };
}
