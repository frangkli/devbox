{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
  inputs.lectern = {
    url = "github:frangkli/lectern";
    flake = false;
  };
  inputs.mbx = {
    url = "github:jdx/mr-boxington/v2.5.1";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  inputs.nix-index-database = {
    url = "github:nix-community/nix-index-database";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { nixpkgs, nix-index-database, lectern, mbx, ... }:
    let
      devbox = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit lectern mbx; };
        modules = [
          ./configuration.nix
          nix-index-database.nixosModules.default
        ];
      };
      inherit (devbox) pkgs;
      system = pkgs.stdenv.hostPlatform.system;
    in
    {
      nixosConfigurations = { inherit devbox; };
      packages.${system}.image = import ./image.nix devbox;
      checks.${system}.lectern = import ./services/lectern/test.nix {
        inherit pkgs lectern;
        user = devbox.config.users.users.frangkli;
      };
    };
}
