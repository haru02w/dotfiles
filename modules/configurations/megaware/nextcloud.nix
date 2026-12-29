{
  den.aspects.megaware.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      # Reached only through cloudflared; TrueNAS-style 30xxx app port.
      services.nginx.virtualHosts.${config.services.nextcloud.hostName}.listen = [
        {
          addr = "127.0.0.1";
          port = 30027;
        }
      ];

      # DATA is mounted by zfs-mount (no mount unit): skip if the pool is missing,
      # else nextcloud-setup installs a new instance on an empty rpool dir.
      systemd.services =
        lib.genAttrs [ "nextcloud-setup" "nextcloud-cron" "nextcloud-update-db" "phpfpm-nextcloud" ]
          (_: {
            unitConfig.ConditionPathIsMountPoint = [
              config.services.nextcloud.home
              config.services.nextcloud.settings.datadirectory
            ];
          });

      # No rpool writes: access logs go to the journal (-> VictoriaLogs), and the
      # Redis cache keeps nothing on disk.
      services.nginx.commonHttpConfig = "access_log syslog:server=unix:/dev/log;";
      services.redis.servers.nextcloud.save = [ ];

      services.nextcloud = {
        enable = true;
        # Pinned: Nextcloud upgrades one major version at a time.
        package = pkgs.nextcloud35;
        hostName = "cloud.haru02w.eu.org";
        home = "/data/services/nextcloud/home";
        https = true;
        configureRedis = true;
        database.createLocally = true;
        config.dbtype = "pgsql";
        maxUploadSize = "15G";
        phpOptions = {
          # The module sets memory_limit to maxUploadSize.
          memory_limit = lib.mkForce "1G";
          "opcache.interned_strings_buffer" = "64";
          "opcache.memory_consumption" = "256";
        };
        settings = {
          datadirectory = "/data/services/nextcloud/data";
          # Requests arrive from cloudflared on localhost.
          trusted_proxies = [
            "127.0.0.1"
            "::1"
          ];
          forwarded_for_headers = [ "HTTP_CF_CONNECTING_IP" ];
          preview_ffmpeg_path = lib.getExe pkgs.ffmpeg;
          # Web upload chunks must stay under Cloudflare's 100 MB request limit
          # (default is 100 MiB, slightly over it).
          "files.chunked_upload.max_size" = 50 * 1024 * 1024;
          # Authelia only: no password form (also not via /login?direct=1) and no
          # passwords for WebDAV/apps, only app tokens from an Authelia login.
          hide_login_form = true;
          token_auth_enforced = true;
          lost_password_link = "disabled";
          # Authelia SSO; provider is set with `occ user_oidc:provider`.
          user_oidc = {
            default_token_endpoint_auth_method = "client_secret_post";
            # Authelia's ID token lacks preferred_username, the uid mapping.
            enrich_login_id_token_with_userinfo = true;
          };
        };
      };
    };
}
