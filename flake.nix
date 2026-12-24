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
        specialArgs = { inherit mbx; };
        modules = [
          ./configuration.nix
          nix-index-database.nixosModules.default
        ];
      };
      inherit (devbox) pkgs;
      system = pkgs.stdenv.hostPlatform.system;
      lecternPackage = pkgs.callPackage "${lectern}/nix/package.nix" { src = lectern; };
      lecternService = import ./services/lectern/service.nix lecternPackage;
      fugaku = devbox.extendModules {
        modules = [ lecternService ./fugaku-check.nix ];
      };
    in
    {
      nixosConfigurations = {
        inherit devbox fugaku;
      };
      packages.${system} = {
        image = import ./image.nix devbox;
        lectern = lecternPackage;
      };
      checks.${system}.lectern = import ./services/lectern/test.nix {
        inherit pkgs lecternService;
        user = fugaku.config.users.users.frangkli;
      };
    };
}
