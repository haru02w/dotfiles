# Photos and videos. Media on DATA/services/immich, database in the shared PostgreSQL
# (the module adds VectorChord), login through Authelia.
# Break-glass: /auth/login?autoLaunch=0 with admin haru02w, password in sops.
{
  den.aspects.megaware.nixos =
    { config, ... }:
    let
      mediaLocation = "/data/services/immich";
      domain = "photos.haru02w.eu.org";
    in
    {
      sops.secrets.immich-oidc-secret.restartUnits = [ "immich-server.service" ];

      services.immich = {
        enable = true;
        # Public traffic arrives from home-proxy over the tailnet (no Cloudflare
        # 100 MB upload limit); the firewall opens the port on tailscale0 only.
        host = "0.0.0.0";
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
          # ML jobs one at a time; the ML service also unloads idle models (below).
          job = {
            faceDetection.concurrency = 1;
            smartSearch.concurrency = 1;
            ocr.concurrency = 1;
          };
        };
        machine-learning.environment = {
          MACHINE_LEARNING_MODEL_TTL = "120";
          # Face, smart search and OCR jobs run in parallel; one thread each instead
          # of all 4 cores each (12 threads on 4 cores) keeps the load sane.
          MACHINE_LEARNING_MODEL_INTRA_OP_THREADS = "1";
        };
      };

      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ config.services.immich.port ];

      systemd.services = {
        # DATA is mounted by zfs-mount (no mount unit): skip if the pool is missing.
        immich-server.unitConfig.ConditionPathIsMountPoint = mediaLocation;
        # Keep ML from competing with the other services.
        immich-machine-learning.serviceConfig = {
          CPUWeight = 20;
          IOWeight = 20;
          # Face, CLIP and OCR models loaded together need more than 3G.
          MemoryMax = "4G";
        };
      };
    };
}
