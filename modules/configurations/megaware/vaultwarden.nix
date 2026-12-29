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
        # $DATA_FOLDER/config.json overrides these: it holds the domain and the SSO
        # settings (sso_only, no admin_token, so /admin is off).
        config = {
          DATA_FOLDER = dataDir;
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
