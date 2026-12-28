{ pkgs, ... }:

{
  # what every process was doing, every 10 seconds for a week
  programs.atop.enable = true;
  systemd.services.atop = {
    environment = {
      LOGINTERVAL = "10";
      LOGGENERATIONS = "6"; # 7 full days and today
    };
    serviceConfig = {
      LogsDirectory = "atop";
      LogsDirectoryMode = "0700"; # command lines can hold secrets
      LimitFSIZE = "2G"; # about twice a busy day
    };
  };
  boot.kernel.sysctl."kernel.task_delayacct" = 1; # or atop shows no disk waits

  # CPU, disk and pressure for the whole machine, every 10 minutes for 30 days
  services.sysstat.enable = true;
  environment.systemPackages = [ pkgs.sysstat ];
  environment.etc."sysconfig/sysstat".text = ''
    HISTORY=30
    COMPRESSAFTER=30
    SADC_OPTIONS="-S DISK"
  '';
}
