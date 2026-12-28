# Photos and videos. Media on DATA/services/immich, database in the shared PostgreSQL
# (the module adds VectorChord), login through Authelia.
# Break-glass: /auth/login?autoLaunch=0 with admin haru02w, password in sops.
{
  den.aspects.megaware.nixos =
    { config, pkgs, ... }:
    let
      mediaLocation = "/data/services/immich";
      domain = "photos.haru02w.eu.org";
    in
    {
      sops.secrets.immich-oidc-secret.restartUnits = [ "immich-server.service" ];

      services.immich = {
        enable = true;
        host = "127.0.0.1";
        port = 30283;
        inherit mediaLocation;
        settings = {
          server.externalDomain = "https://${domain}";
          newVersionCheck.enabled = false;
          passwordLogin.enabled = true;
          oauth = {
            enabled = true;
            issuerUrl = "https://auth.haru02w.eu.org";
            clientId = "immich";
            clientSecret._secret = config.sops.secrets.immich-oidc-secret.path;
            scope = "openid email profile";
            tokenEndpointAuthMethod = "client_secret_basic";
            buttonText = "Login with Authelia";
            # Logins link to an existing user with the same email.
            autoRegister = true;
            autoLaunch = true;
          };
          # ML jobs one at a time, at night only (immich-ml-nightly below).
          job = {
            faceDetection.concurrency = 1;
            smartSearch.concurrency = 1;
            ocr.concurrency = 1;
          };
        };
        machine-learning.environment.MACHINE_LEARNING_MODEL_TTL = "120";
      };

      sops.secrets.immich-api-key = { };

      # ML job queues stay paused by day (the pause persists across restarts), so
      # uploads only queue work. Each night the queues run until empty, even past 08:00.
      # The ML service itself stays up for search queries, with models unloaded when idle.
      systemd.timers.immich-ml-nightly = {
        wantedBy = [ "timers.target" ];
        timerConfig.OnCalendar = "*-*-* 02:00:00";
      };

      systemd.services = {
        immich-ml-nightly = {
          after = [ "immich-server.service" ];
          requires = [ "immich-server.service" ];
          path = [
            pkgs.curl
            pkgs.jq
          ];
          serviceConfig = {
            Type = "oneshot";
            DynamicUser = true;
            LoadCredential = "api-key:${config.sops.secrets.immich-api-key.path}";
            TimeoutStartSec = "infinity";
          };
          script = ''
            api=http://127.0.0.1:${toString config.services.immich.port}/api
            key=$(< "$CREDENTIALS_DIRECTORY/api-key")
            call() { curl -fsS -H "x-api-key: $key" -H 'content-type: application/json' "$@"; }
            queues=(faceDetection smartSearch ocr)
            pause() { for q in "''${queues[@]}"; do call -X PUT "$api/queues/$q" -d "{\"isPaused\":$1}" >/dev/null; done; }

            trap 'pause true' EXIT
            pause false
            # Also queue assets that never got a result (force=false skips done ones).
            for q in "''${queues[@]}"; do
              call -X PUT "$api/jobs/$q" -d '{"command":"start","force":false}' >/dev/null
            done
            while sleep 60; do
              left=$(call "$api/queues" | jq '[.[] | select(.name == ("faceDetection","smartSearch","ocr")) | .statistics | .active + .waiting + .delayed] | add')
              echo "ML jobs left: $left"
              [ "$left" -eq 0 ] && break
            done
          '';
        };

        # DATA is mounted by zfs-mount (no mount unit): skip if the pool is missing.
        immich-server.unitConfig.ConditionPathIsMountPoint = mediaLocation;
        # Keep the nightly batch from competing with the other services.
        immich-machine-learning.serviceConfig = {
          CPUWeight = 20;
          IOWeight = 20;
          MemoryMax = "3G";
        };
      };
    };
}
