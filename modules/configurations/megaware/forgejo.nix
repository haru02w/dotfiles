# Git forge in a NixOS container ("forgejo") on br0: its own LAN IP from the router's
# DHCP, and its own tailnet node. Reachable only from the LAN and the tailnet:
#   web  https://forgejo.tail1edc7.ts.net (tailscale serve; Authelia needs HTTPS)
#   ssh  git@forgejo:<owner>/<repo>.git, port 22 (Forgejo's built-in SSH server)
# Data stays on the host: dataset DATA/services/forgejo (bind-mounted), the database
# in the shared PostgreSQL (socket bind-mounted). The container root is under
# /var/lib/nixos-containers (dataset DATA/services/nixos-containers), not rpool.
# Login only through Authelia; every lldap user may log in, lldap_admin are admins.
# Break-glass: `nixos-container root-login forgejo`, then the `forgejo admin` CLI.
{
  den.aspects.megaware.nixos =
    { config, ... }:
    let
      inherit (config.sops) secrets;
      stateDir = "/data/services/forgejo";
      tailnetName = "forgejo.tail1edc7.ts.net";
      # Postgres peer auth maps the socket peer's uid to a host user name, so the
      # host and the container share this uid/gid.
      uid = 986;
      gid = 980;
      secretMount = name: {
        "/run/secrets/${name}".hostPath = secrets.${name}.path;
      };
    in
    {
      users.users.forgejo = {
        isSystemUser = true;
        group = "forgejo";
        inherit uid;
      };
      users.groups.forgejo.gid = gid;

      services.postgresql = {
        ensureDatabases = [ "forgejo" ];
        ensureUsers = [
          {
            name = "forgejo";
            ensureDBOwnership = true;
          }
        ];
      };

      # The container bind-mounts /run/postgresql: keep the directory across PostgreSQL
      # restarts, or the mount keeps pointing at the deleted one.
      systemd.services.postgresql.serviceConfig.RuntimeDirectoryPreserve = "yes";

      sops.secrets = {
        forgejo-oidc-secret = {
          owner = "forgejo";
          restartUnits = [ "container@forgejo.service" ];
        };
      };

      containers.forgejo = {
        autoStart = true;
        privateNetwork = true;
        hostBridge = "br0";
        enableTun = true;
        bindMounts = {
          ${stateDir} = {
            hostPath = stateDir;
            isReadOnly = false;
          };
          "/run/postgresql" = {
            hostPath = "/run/postgresql";
            isReadOnly = false;
          };
        }
        // secretMount "forgejo-oidc-secret"
        // secretMount "forgejo-runner-secret";
        config =
          { lib, pkgs, ... }@container:
          let
            cfg = container.config.services.forgejo;
            cli = "${lib.getExe cfg.package} --work-path ${stateDir} --config ${cfg.customDir}/conf/app.ini";
          in
          {
            system.stateVersion = "26.05";

            networking = {
              useNetworkd = true;
              useHostResolvConf = lib.mkForce false;
              interfaces.eth0.useDHCP = true;
              firewall.allowedTCPPorts = [
                22
                80
              ];
            };
            services.resolved.enable = true;
            # Persistent (DATA); the host uploads it to VictoriaLogs (journal-upload-forgejo).
            services.journald.settings.Journal.SystemMaxUse = "256M";

            services.tailscale = {
              enable = true;
              openFirewall = true;
              # Logged in once by hand (`tailscale up`); the state is on DATA.
            };
            systemd.services.tailscale-serve = {
              wantedBy = [ "multi-user.target" ];
              after = [ "tailscaled.service" ];
              wants = [ "tailscaled.service" ];
              path = [ pkgs.tailscale ];
              # Needs HTTPS certificates enabled for the tailnet; retries until then.
              script = "tailscale serve --bg --https=443 http://127.0.0.1:3000";
              serviceConfig = {
                Type = "oneshot";
                Restart = "on-failure";
                RestartSec = 60;
              };
            };

            # http://forgejo (short name, LAN or tailnet) -> the HTTPS name. No CA signs
            # certificates for a bare "forgejo", so https://forgejo cannot work.
            services.nginx = {
              enable = true;
              virtualHosts.redirect = {
                default = true;
                locations."/".return = "301 https://${tailnetName}$request_uri";
              };
            };

            users.users.forgejo.uid = uid;
            users.groups.forgejo.gid = gid;

            services.forgejo = {
              enable = true;
              inherit stateDir;
              database = {
                type = "postgres";
                socket = "/run/postgresql";
                # The host's PostgreSQL: a local one would take over the shared socket.
                createDatabase = false;
              };
              lfs.enable = true;
              settings = {
                server = {
                  DOMAIN = tailnetName;
                  ROOT_URL = "https://${tailnetName}/";
                  HTTP_ADDR = "127.0.0.1";
                  HTTP_PORT = 3000;
                  START_SSH_SERVER = true;
                  BUILTIN_SSH_SERVER_USER = "git";
                  # Resolves on the tailnet (MagicDNS) and on the LAN (DHCP name).
                  SSH_DOMAIN = "forgejo";
                  SSH_PORT = 22;
                  SSH_LISTEN_PORT = 22;
                };
                service = {
                  # Accounts come only from Authelia (created on first login).
                  DISABLE_REGISTRATION = false;
                  ALLOW_ONLY_EXTERNAL_REGISTRATION = true;
                  SHOW_REGISTRATION_BUTTON = false;
                  ENABLE_INTERNAL_SIGNIN = false;
                  REQUIRE_SIGNIN_VIEW = true;
                };
                oauth2_client = {
                  ENABLE_AUTO_REGISTRATION = true;
                  USERNAME = "preferred_username";
                  ACCOUNT_LINKING = "auto";
                };
                openid.ENABLE_OPENID_SIGNIN = false;
                session.COOKIE_SECURE = true;
                mailer.ENABLED = false;
                actions.ENABLED = true;
              };
            };
            systemd.services.forgejo = {
              # Port 22.
              serviceConfig = {
                AmbientCapabilities = lib.mkForce [ "CAP_NET_BIND_SERVICE" ];
                CapabilityBoundingSet = lib.mkForce [ "CAP_NET_BIND_SERVICE" ];
                PrivateUsers = lib.mkForce false;
              };
              # The database holds the Authelia login source and the runner
              # registration (forgejo-actions.nix): create or update both on start.
              preStart = lib.mkAfter ''
                auth="${cli} admin auth"
                args=(--name authelia --provider openidConnect --key forgejo
                  --secret "$(< /run/secrets/forgejo-oidc-secret)"
                  --auto-discover-url https://auth.haru02w.eu.org/.well-known/openid-configuration
                  --scopes openid --scopes email --scopes profile --scopes groups
                  --group-claim-name groups --admin-group lldap_admin --skip-local-2fa)
                id=
                while read -r i name _; do
                  if [ "$name" = authelia ]; then id=$i; fi
                done < <($auth list)
                if [ -n "$id" ]; then
                  $auth update-oauth --id "$id" "''${args[@]}"
                else
                  $auth add-oauth "''${args[@]}"
                fi
                ${cli} forgejo-cli actions register --name megaware \
                  --secret-file /run/secrets/forgejo-runner-secret >/dev/null
              '';
            };
          };
      };

      # The container's journal is on DATA; send it to VictoriaLogs like the host's.
      systemd.services.journal-upload-forgejo = {
        wantedBy = [ "multi-user.target" ];
        after = [
          "victorialogs.service"
          "container@forgejo.service"
        ];
        serviceConfig = {
          ExecStart = toString [
            "${config.systemd.package}/lib/systemd/systemd-journal-upload"
            "--directory=/var/lib/nixos-containers/forgejo/var/log/journal"
            "--url=http://127.0.0.1:9428/insert/journald"
            # On DATA, next to the journal: the journal survives reboots, so must the cursor.
            "--save-state=/var/lib/nixos-containers/.forgejo-journal-upload.state"
          ];
          Restart = "always";
          RestartSec = 30;
        };
      };
    };
}
