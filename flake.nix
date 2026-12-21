{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs = { nixpkgs, ... }:
    let
      devbox = nixpkgs.lib.nixosSystem {
        modules = [ ./configuration.nix ];
      };
      system = devbox.pkgs.stdenv.hostPlatform.system;
    in
    {
      nixosConfigurations.devbox = devbox;
      packages.${system}.image = import ./image.nix devbox;
    };
}
