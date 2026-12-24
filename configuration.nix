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

  # the kernel logs to hvc0, but nothing serves a login there and boot would wait 90s for it
  systemd.services."serial-getty@hvc0".enable = false;

  # machines from older images set container=oci, so systemd skips the final sync on reboot
  systemd.shutdown.sync = pkgs.writeShellScript "sync" "exec ${pkgs.coreutils}/bin/sync";

  services.tailscale = {
    enable = true;
    extraSetFlags = [
      "--ssh"
      "--accept-dns=false"
    ];
  };

  virtualisation.docker = {
    enable = true;
    daemon.settings = {
      live-restore = true; # containers keep running through docker restarts and nixos switches

      # docker bypasses the nixos firewall, so publish ports on loopback by default
      ip = "127.0.0.1"; # docker run
      default-network-opts.bridge."com.docker.network.bridge.host_binding_ipv4" = "127.0.0.1"; # compose
    };
  };

  documentation.enable = true;
  documentation.man.enable = true;

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  users.users.frangkli = {
    isNormalUser = true;
    uid = 1000;
    extraGroups = [
      "wheel"
      "docker"
    ];
    linger = true;
  };

  # privilege separation for exe-init's SSH server
  users.groups.sshd = { };
  users.users.sshd = {
    isSystemUser = true;
    group = "sshd";
    home = "/var/empty";
  };

  security.sudo.wheelNeedsPassword = false;

  programs.nh.enable = true;
  programs.nix-index-database.comma.enable = true;
  programs.nix-ld.enable = true;

  # wheels with native code need uv's own Python, since the NixOS one can't find libstdc++
  environment.etc."uv/uv.toml".text = ''
    python-preference = "only-managed"
  '';

  environment.sessionVariables.PATH = [
    "$HOME/.local/share/vite-plus/bin"
    "$HOME/.local/share/mise/shims"
    "$HOME/.local/bin"
    "$HOME/.local/share/vite-plus/fallback-bin"
  ];

  systemd.user.services.update-coding-agents = {
    description = "Update fast-moving developer tools with mise";
    startAt = "daily";
    unitConfig.ConditionUser = "frangkli";
    unitConfig.ConditionPathExists = "%h/.config/mise/config.toml";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.mise}/bin/mise upgrade --global codex claude-code agy http:boat github:voidzero-dev/vite-plus";
    };
  };

  environment.systemPackages = with pkgs; [
    (writeShellApplication {
      name = "join-tailnet";
      runtimeInputs = [ coreutils systemd curl jq tailscale ];
      text = builtins.readFile ./join-tailnet.sh;
    })
    chezmoi
    mise
    git
    gh
    prek
    betterleaks
    neovim
    starship
    atuin
    zoxide
    ripgrep
    fd
    jq
    just
    rsync
    strace

    # Native build tools
    stdenv.cc
    gnumake
    pkg-config

    # Language toolchains
    python3
    uv
    rustup
  ];

  system.stateVersion = "26.11";
}
