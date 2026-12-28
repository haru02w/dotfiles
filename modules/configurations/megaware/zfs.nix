{
  den.aspects.megaware.nixos = {
    # Must match the hostid the pools were created/imported with.
    networking.hostId = "d6bc9214";

    boot = {
      supportedFilesystems = [ "zfs" ];
      zfs = {
        devNodes = "/dev/disk/by-id";
        forceImportRoot = false;
        # HDD pool (4x 4TB raidz1, ex-TrueNAS): /data/services/*, user homes.
        extraPools = [ "DATA" ];
      };
    };

    # User data lives on the HDD pool. nofail: if DATA can't import, boot
    # continues and the (empty) rpool /home/haru02w is still usable.
    fileSystems."/home/haru02w" = {
      device = "DATA/users/haru02w";
      fsType = "zfs";
      options = [ "nofail" ];
    };

    # Default ARC max is half the RAM (~8 GB) and shrinks too slowly under pressure;
    # the services (Immich ML, Nextcloud, ...) ran out of memory with it.
    boot.extraModprobeConfig = "options zfs zfs_arc_max=${toString (4 * 1024 * 1024 * 1024)}";

    services.zfs = {
      autoScrub = {
        enable = true;
        interval = "monthly";
      };
      trim.enable = true;
    };

    # No swap partition (swap on ZFS is unsafe); compressed RAM swap instead.
    zramSwap.enable = true;
  };
}
