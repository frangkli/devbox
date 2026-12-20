{ modulesPath, pkgs, ... }:

{
  imports = [ "${modulesPath}/profiles/docker-container.nix" ];

  nixpkgs.hostPlatform = "x86_64-linux";

  installer.cloneConfig = false;
  system.installer.channel.enable = false;

  # exe.dev: network, hostname, DNS and /etc/hosts set by exe-init before NixOS boots
  networking = {
    hostName = "";
    useDHCP = false;
    resolvconf.enable = false;
  };
  environment.etc.hosts.enable = false;

  documentation.enable = true;
  documentation.man.enable = true;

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
    rsync
    strace
  ];

  system.stateVersion = "26.11";
}
