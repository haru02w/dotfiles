# User directory for Authelia. Users and groups live in lldap's database;
# manage them in its web UI: ssh -L 30170:localhost:30170 megaware
{
  den.aspects.megaware.nixos =
    { config, ... }:
    let
      inherit (config.sops) placeholder secrets;
      restart.restartUnits = [ "lldap.service" ];
    in
    {
      sops.secrets = {
        lldap-admin-password = restart;
        # Derives the key that encrypts all user passwords: losing it breaks every login.
        lldap-key-seed = restart;
        lldap-jwt-secret = restart;
      };
      sops.templates."lldap.env" = restart // {
        content = ''
          LLDAP_KEY_SEED=${placeholder.lldap-key-seed}
          LLDAP_JWT_SECRET=${placeholder.lldap-jwt-secret}
        '';
      };

      services.lldap = {
        enable = true;
        database = {
          createLocally = true;
          type = "postgresql";
        };
        settings = {
          ldap_base_dn = "dc=haru02w,dc=eu,dc=org";
          ldap_host = "127.0.0.1";
          ldap_port = 30389;
          http_host = "127.0.0.1";
          http_port = 30170;
          http_url = "http://localhost:30170";
          force_ldap_user_pass_reset = "always";
          # The key comes from LLDAP_KEY_SEED.
          key_file = "";
        };
        # DynamicUser cannot own sops files: pass them as systemd credentials.
        environment.LLDAP_LDAP_USER_PASS_FILE = "%d/admin-password";
        environmentFile = config.sops.templates."lldap.env".path;
      };
      systemd.services.lldap.serviceConfig.LoadCredential = [
        "admin-password:${secrets.lldap-admin-password.path}"
      ];
    };
}
