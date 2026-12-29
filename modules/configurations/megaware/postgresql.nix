# Shared PostgreSQL for megaware services, on the DATA pool. Dataset
# DATA/services/postgres has recordsize=16K (two 8 KB pages per record), compression=lz4.
{
  den.aspects.megaware.nixos =
    { pkgs, ... }:
    let
      dataDir = "/data/services/postgres/18";
    in
    {
      services.postgresql = {
        enable = true;
        # Pinned: a major bump needs a manual cluster upgrade into a new dataDir.
        package = pkgs.postgresql_18;
        inherit dataDir;
        # ZFS is copy-on-write: a page cannot be half-written.
        settings.full_page_writes = false;
      };

      # DATA is mounted by zfs-mount (no mount unit): skip if the pool is missing,
      # else initdb runs on an empty rpool dir.
      systemd.services.postgresql.unitConfig.ConditionPathIsMountPoint = "/data/services/postgres";

      # Outside /var/lib, so the module does not create it.
      systemd.tmpfiles.rules = [ "d ${dataDir} 0700 postgres postgres -" ];
    };
}
