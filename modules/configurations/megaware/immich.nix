# ML model cache /var/cache/immich is dataset DATA/services/immich-ml-cache (L2ARC-backed):
# on rpool's USB disks the 1.1 GB text model took ~60 s to load, so every search after
# the idle unload took a minute. Its job queue (/var/lib/redis-immich) is dataset
# DATA/services/redis-immich, so it does not write to rpool.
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
        # 100 MB upload limit).
        host = "0.0.0.0";
        port = 30283;
        inherit mediaLocation;
        # These ports listen on all interfaces: only the firewall keeps them local.
        environment = {
          IMMICH_TELEMETRY_INCLUDE = "all";
          IMMICH_API_METRICS_PORT = "30281";
          IMMICH_MICROSERVICES_METRICS_PORT = "30282";
          NO_COLOR = "1";
        };
        settings = {
          server.externalDomain = "https://${domain}";
          newVersionCheck.enabled = false;
          passwordLogin.enabled = false;
          oauth = {
            enabled = true;
            issuerUrl = "https://auth.haru02w.eu.org";
            clientId = "immich";
            clientSecret._secret = config.sops.secrets.immich-oidc-secret.path;
            scope = "openid email profile";
            tokenEndpointAuthMethod = "client_secret_basic";
            buttonText = "Login with Authelia";
            autoRegister = true;
            autoLaunch = true;
          };
          # Multilingual (Portuguese + English). Changing it requires re-running the
          # "Smart Search: All" job.
          machineLearning.clip.modelName = "ViT-B-32-SigLIP2-256__webli";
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
          NO_COLOR = "1";
        };
      };

      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ config.services.immich.port ];

      systemd.services = {
        # DATA is mounted by zfs-mount (no mount unit): skip if the pool is missing.
        immich-server.unitConfig.ConditionPathIsMountPoint = mediaLocation;
        # No MemoryMax: face, SigLIP2 and OCR models together passed 6G in big backlogs,
        # and the OOM kills failed every running job. Spikes go to swap instead.
        immich-machine-learning.serviceConfig = {
          CPUWeight = 20;
          IOWeight = 20;
        };
      };
    };
}
