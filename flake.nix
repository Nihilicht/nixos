{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  # inputs.nix-index-database.url = "github:nix-community/nix-index-database";
  # inputs.nix-index-database.inputs.nixpkgs.follows = "nixpkgs";

  outputs = { self, nixpkgs, ...}: 
  let
    # This is the single source of truth for your architecture.
    system = "x86_64-linux";
  in {
    nixosConfigurations."nihilicht-sagittarius" = nixpkgs.lib.nixosSystem {
      inherit system;
      modules = [
        ./hosts/nihilicht-sagittarius
        ({ ... }: {
          nix.registry.nixpkgs.flake = nixpkgs;
        })
      ];
    };
  };
}
