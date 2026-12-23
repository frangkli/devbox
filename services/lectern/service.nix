package:
{ lib, ... }:
{
  systemd.user.services.lectern = {
    description = "Lectern document reader";
    wantedBy = [ "default.target" ];
    unitConfig.ConditionUser = "frangkli";
    environment = {
      HOST = "127.0.0.1";
      PORT = "7777";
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
