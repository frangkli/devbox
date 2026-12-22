{ config, pkgs, ... }:

let
  toplevel = config.system.build.toplevel;
  closure = pkgs.closureInfo { rootPaths = [ toplevel ]; };
in
pkgs.dockerTools.buildLayeredImage {
  name = "devbox";
  tag = "local";

  extraCommands = ''
    mkdir -p bin etc
    install -m755 ${toplevel}/init init
    install -m444 ${closure}/registration nix-path-registration

    # exe-init picks the SSH shell before NixOS sets up /bin/sh
    ln -s ${config.environment.binsh} bin/sh
    ln -s sh bin/bash
    ln -s ${toplevel}/sw/bin/join-tailnet bin/join-tailnet
  '';

  config = {
    Cmd = [ "/init" ];
    Env = [ "container=oci" ];
    Labels = {
      "exe.dev/login-user" = config.users.users.frangkli.name;
      "org.opencontainers.image.source" = "https://github.com/frangkli/devbox";
    };
  };
}
