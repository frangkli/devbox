{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
  inputs.nix-index-database = {
    url = "github:nix-community/nix-index-database";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { nixpkgs, nix-index-database, ... }:
    let
      devbox = nixpkgs.lib.nixosSystem {
        modules = [
          ./configuration.nix
          nix-index-database.nixosModules.default
        ];
      };
      system = devbox.pkgs.stdenv.hostPlatform.system;
    in
    {
      nixosConfigurations.devbox = devbox;
      packages.${system}.image = import ./image.nix devbox;
    };
}
