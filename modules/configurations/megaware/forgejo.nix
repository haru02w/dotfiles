# Git forge. Web and HTTPS git through the Cloudflare tunnel (git.haru02w.eu.org ->
# 127.0.0.1:30030). Git over SSH through home-proxy (git-ssh.haru02w.eu.org:2222 ->
# tailnet :30022, PROXY protocol). State is dataset DATA/services/forgejo, the database
# is the shared PostgreSQL. Login only through Authelia; every lldap user may log in.
# Break-glass: the `forgejo admin` CLI as user forgejo (no local password logins).
{
  den.aspects.megaware.nixos =
    { config, lib, ... }:
    let
      cfg = config.services.forgejo;
      domain = "git.haru02w.eu.org";
      sshPort = 30022;
      secret = config.sops.secrets.forgejo-oidc-secret.path;
    in
    {
      sops.secrets.forgejo-oidc-secret = {
        owner = cfg.user;
        restartUnits = [ "forgejo.service" ];
      };

      services.forgejo = {
        enable = true;
        stateDir = "/data/services/forgejo";
        database = {
          type = "postgres";
          createDatabase = true;
        };
        lfs.enable = true;
        settings = {
          server = {
            DOMAIN = domain;
            ROOT_URL = "https://${domain}/";
            HTTP_ADDR = "127.0.0.1";
            HTTP_PORT = 30030;
            START_SSH_SERVER = true;
            BUILTIN_SSH_SERVER_USER = "git";
            SSH_DOMAIN = "git-ssh.haru02w.eu.org";
            # Port shown in clone URLs (home-proxy); Forgejo listens on sshPort.
            SSH_PORT = 2222;
            SSH_LISTEN_PORT = sshPort;
            # home-proxy sends the client address in a PROXY header.
            SSH_SERVER_USE_PROXY_PROTOCOL = true;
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

      # The Authelia login source lives in the database: create or update it on start.
      systemd.services.forgejo.preStart = lib.mkAfter ''
        cli="${lib.getExe cfg.package} --work-path ${cfg.stateDir} --config ${cfg.customDir}/conf/app.ini admin auth"
        args=(--name authelia --provider openidConnect --key forgejo --secret "$(< ${secret})"
          --auto-discover-url https://auth.haru02w.eu.org/.well-known/openid-configuration
          --scopes openid --scopes email --scopes profile --scopes groups
          --group-claim-name groups --admin-group lldap_admin --skip-local-2fa)
        id=
        while read -r i name _; do
          if [ "$name" = authelia ]; then id=$i; fi
        done < <($cli list)
        if [ -n "$id" ]; then
          $cli update-oauth --id "$id" "''${args[@]}"
        else
          $cli add-oauth "''${args[@]}"
        fi
      '';
      systemd.services.forgejo.unitConfig.ConditionPathIsMountPoint = cfg.stateDir;

      # Only home-proxy reaches the SSH server, over the tailnet.
      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ sshPort ];
    };
}
