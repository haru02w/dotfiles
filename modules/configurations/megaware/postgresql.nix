# Shared PostgreSQL for megaware services, on the DATA pool.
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
      };

      # Outside /var/lib, so the module does not create it.
      systemd.tmpfiles.rules = [ "d ${dataDir} 0700 postgres postgres -" ];
    };
}
