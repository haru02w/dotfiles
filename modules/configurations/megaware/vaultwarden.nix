{
  den.aspects.megaware.nixos =
    let
      dataDir = "/data/services/vaultwarden/data";
    in
    {
      services.vaultwarden = {
        enable = true;
        dbBackend = "postgresql";
        configurePostgres = true;
        # A $DATA_FOLDER/config.json (written by /admin) would override these.
        config = {
          DATA_FOLDER = dataDir;
          DOMAIN = "https://bw.haru02w.eu.org";
          SIGNUPS_ALLOWED = false;
          IP_HEADER = "CF-Connecting-IP";
          ROCKET_ADDRESS = "127.0.0.1";
          ROCKET_PORT = 30032;
        };
      };

      systemd.services.vaultwarden = {
        # DATA is mounted by zfs-mount (no mount unit): skip if the pool is missing.
        unitConfig.ConditionPathIsMountPoint = dataDir;
        serviceConfig.ReadWritePaths = [ dataDir ];
      };
      systemd.tmpfiles.rules = [ "d ${dataDir} 0700 vaultwarden vaultwarden -" ];
    };
}
