{ config, pkgs, ... }:

{
  environment.systemPackages = [
    (pkgs.writeShellApplication {
      name = "fugaku-check";
      runtimeInputs = with pkgs; [ coreutils gnugrep gnused systemd util-linux config.services.tailscale.package ];
      text = builtins.readFile ./fugaku-check.sh;
    })
  ];
}
