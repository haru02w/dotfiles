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
    # l2arc_noprefetch=0: also keep sequential reads in the NVMe L2ARC (nvme.nix), so
    # Immich's 1.1 GB text model loads from the NVMe instead of the HDDs.
    boot.extraModprobeConfig = ''
      options zfs zfs_arc_max=${toString (4 * 1024 * 1024 * 1024)} l2arc_noprefetch=0
    '';

    # rpool only boots the system (its disks are slow USB HDDs). Created once:
    #   DATA/system/tmp -> /tmp, DATA/system/var-tmp -> /var/tmp (sync=disabled)
    #   zfs set atime=off rpool/root rpool/var rpool/home
    # Services keep their state on DATA (see the service modules).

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
