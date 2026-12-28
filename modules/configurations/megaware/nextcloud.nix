{
  den.aspects.megaware.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      # Public traffic arrives from home-proxy over the tailnet (no Cloudflare
      # 100 MB upload limit); the firewall opens the port on tailscale0 only.
      services.nginx.virtualHosts.${config.services.nextcloud.hostName}.listen = [
        {
          addr = "0.0.0.0";
          port = 30027;
        }
      ];
      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 30027 ];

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
          # home-proxy (tailnet IP); localhost for local tools.
          trusted_proxies = [
            "100.109.250.48"
            "127.0.0.1"
            "::1"
          ];
          forwarded_for_headers = [ "HTTP_X_FORWARDED_FOR" ];
          preview_ffmpeg_path = lib.getExe pkgs.ffmpeg;
          # Web upload chunks must stay under Cloudflare's 100 MB request limit
          # (default is 100 MiB, slightly over it).
          "files.chunked_upload.max_size" = 50 * 1024 * 1024;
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
