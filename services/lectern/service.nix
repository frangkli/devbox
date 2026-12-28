{ config, lectern, lib, pkgs, ... }:

let
  package = pkgs.callPackage "${lectern}/nix/package.nix" { src = lectern; };
  port = "7777";
  serve = "${lib.getExe config.services.tailscale.package} serve";
in
{
  # The Serve config file uses the same scheme on both sides. Lectern speaks HTTP locally.
  systemd.services.lectern-https = lib.mkIf config.services.tailscale.enable {
    description = "Serve Lectern over HTTPS on the tailnet";
    wantedBy = [ "multi-user.target" "tailscaled.service" ];
    after = [ "tailscaled.service" ];
    partOf = [ "tailscaled.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${serve} --service=svc:lectern --https=${port} http://127.0.0.1:${port}";
      ExecStop = "${serve} clear svc:lectern";
      Restart = "on-failure";
      RestartSec = "5s";
    };
  };

  systemd.user.services.lectern = {
    description = "Lectern document reader";
    wantedBy = [ "default.target" ];
    unitConfig.ConditionUser = "frangkli";
    environment = {
      HOST = "127.0.0.1";
      PORT = port;
      LECTERN_ROOTS = "%h/workspace:%h/.t3/projects";
      LECTERN_NOTES = "%h/workspace/notes";
    };
    serviceConfig = {
      ExecStart = lib.getExe package;
      Restart = "on-failure";
      RestartSec = "5s";
      # Read history contains copies of documents and outlives package updates.
      StateDirectory = "lectern";
      StateDirectoryMode = "0700";
      UMask = "0077";
      NoNewPrivileges = true;
    };
  };
}
