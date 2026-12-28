{ modulesPath, pkgs, ... }:

{
  imports = [
    "${modulesPath}/profiles/docker-container.nix"
    ./monitoring.nix
    ./rust-builds.nix
    ./services/lectern/service.nix
  ];

  nixpkgs.hostPlatform = "x86_64-linux";

  installer.cloneConfig = false;
  system.installer.channel.enable = false;

  time.timeZone = "America/Los_Angeles";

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
      "--operator=frangkli" # publish previews without sudo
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

  # Chrome builds that Playwright, agent-browser and T3 download for themselves.
  # nixpkgs patches Playwright's Chromium against the same libraries.
  programs.nix-ld.libraries = with pkgs; [
    alsa-lib
    at-spi2-core
    cairo
    cups
    dbus
    expat
    glib
    libgbm
    libGL
    libxkbcommon
    nspr
    nss
    pango
    systemd
    vulkan-loader
    libx11
    libxcb
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxrandr
  ];
  fonts.enableDefaultPackages = true;

  # hooks here need no approval, which T3 can't ask for
  environment.etc."codex/hooks.json".source = "/home/frangkli/.codex/hooks.json";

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
    description = "Update the global mise tools";
    startAt = "daily";
    enableDefaultPath = false; # use the login PATH, since some tools run sh and node when they install
    unitConfig.ConditionUser = "frangkli";
    unitConfig.ConditionPathExists = "%h/.config/mise/config.toml";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.mise}/bin/mise upgrade --global";
    };
  };

  environment.systemPackages = with pkgs; [
    (writeShellApplication {
      name = "join-tailnet";
      runtimeInputs = [ coreutils systemd curl jq tailscale ];
      text = builtins.readFile ./join-tailnet.sh;
    })
    (writeShellApplication {
      name = "devbox-check";
      runtimeInputs = [ coreutils gnugrep gnused systemd util-linux tailscale ];
      text = builtins.readFile ./devbox-check.sh;
    })
    chezmoi
    mise
    git
    mergiraf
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
    yq-go
    ast-grep
    just
    rsync
    strace
    hyperfine
    shellcheck
    shfmt
    actionlint
    git-lfs

    # Files, processes and networking
    file
    xxd
    wget
    zip
    unzip
    openssl
    perl
    tree
    bc
    lsof
    psmisc
    gettext
    dnsutils
    moreutils
    inotify-tools
    socat

    # Database tools
    postgresql_18
    sqlite
    duckdb

    # Native build tools
    stdenv.cc
    gnumake
    pkg-config
    cmake
    ninja
    gdb
    protobuf

    # Language toolchains
    python3
    uv
    rustup
    elan
    z3
  ];

  system.stateVersion = "26.11";
}
