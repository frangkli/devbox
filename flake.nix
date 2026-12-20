{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs = { nixpkgs, ... }: {
    nixosConfigurations.devbox = nixpkgs.lib.nixosSystem {
      modules = [ ./configuration.nix ];
    };
  };
}
