{ pkgs, ... }:

{
  nixpkgs.hostPlatform = "x86_64-linux";

  # exe.dev: userspace only
  boot.isContainer = true;

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  users.users.frangkli = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    linger = true;
  };

  security.sudo.wheelNeedsPassword = false;
  programs.nix-ld.enable = true;

  environment.systemPackages = with pkgs; [
    git
    gh
    ripgrep
    fd
    jq
    just
    python3
  ];

  system.stateVersion = "26.11";
}
