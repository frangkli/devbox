{ mbx, pkgs, ... }:

let
  mbxPackage = mbx.packages.${pkgs.stdenv.hostPlatform.system}.mbx;
in
{
  environment.systemPackages = [ mbxPackage ];

  environment.sessionVariables = {
    PATH = [ "${mbxPackage}/libexec/mbx" ]; # mbx's cargo wrapper, ahead of rustup's cargo
    MBX_CACHE_DIR = "/build/mbx";
    MBX_GC_MAX_TOTAL_SIZE = "200GiB"; # the default is a small share of /build and evicts useful builds
    CARGO_PROFILE_DEV_DEBUG = "line-tables-only"; # full debug info more than doubles target/
  };

  # worktrees can share disk blocks on XFS, but not on the ext4 root
  systemd.services.build-volume = {
    description = "Mount the XFS build volume";
    wantedBy = [ "multi-user.target" ];
    before = [ "systemd-user-sessions.service" ]; # mounted before agents start, unmounted after they stop
    restartIfChanged = false;
    path = with pkgs; [
      util-linux
      xfsprogs
    ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStop = "${pkgs.util-linux}/bin/umount /build";
    };
    script = ''
      image=/var/lib/build.xfs
      if [ ! -e "$image" ]; then
        blocks=$(stat --file-system --format=%b /)
        truncate -s "$((blocks / 10 * 3 * 4))K" "$image.new" # 30% of the disk, used only as builds fill it
        mkfs.xfs -qf "$image.new"
        mv "$image.new" "$image"
      fi
      mkdir -p /build
      mount -o loop,discard "$image" /build
      losetup --direct-io=on "$(findmnt -no SOURCE /build)" # or its page cache counts against the agents' memory limit
      install -d -o frangkli -g users /build/mbx
    '';
  };
}
