# SSO (OpenID Connect) for megaware apps, users from lldap.
# OIDC client secrets: only the pbkdf2 digest is here; the plaintext lives in each app.
{
  den.aspects.megaware.nixos =
    { config, lib, ... }:
    let
      inherit (config.sops) secrets;
      inherit (config.services.lldap) settings;
      instance = config.services.authelia.instances.main;
      unit = "authelia-main.service";
      domain = "haru02w.eu.org";
      mail = "joaovictormillane@gmail.com";

      # Shared by all clients; per-client settings follow the Authelia integration guides.
      client = {
        public = false;
        authorization_policy = "two_factor";
        require_pkce = true;
        pkce_challenge_method = "S256";
        response_types = [ "code" ];
        access_token_signed_response_alg = "none";
        userinfo_signed_response_alg = "none";
      };
    in
    {
      sops.secrets =
        lib.genAttrs
          [
            "authelia-jwt-secret"
            "authelia-session-secret"
            "authelia-storage-key"
            "authelia-oidc-hmac"
            "authelia-oidc-jwk"
            "authelia-ldap-password"
            "authelia-smtp-password"
          ]
          (_: {
            restartUnits = [ unit ];
          });

      services.postgresql = {
        ensureDatabases = [ instance.user ];
        ensureUsers = [
          {
            name = instance.user;
            ensureDBOwnership = true;
          }
        ];
      };

      services.authelia.instances.main = {
        enable = true;
        secrets = {
          jwtSecretFile = secrets.authelia-jwt-secret.path;
          sessionSecretFile = secrets.authelia-session-secret.path;
          storageEncryptionKeyFile = secrets.authelia-storage-key.path;
          oidcHmacSecretFile = secrets.authelia-oidc-hmac.path;
          oidcIssuerPrivateKeyFile = secrets.authelia-oidc-jwk.path;
        };
        environmentVariables = {
          AUTHELIA_AUTHENTICATION_BACKEND_LDAP_PASSWORD_FILE = "%d/ldap-password";
          AUTHELIA_NOTIFIER_SMTP_PASSWORD_FILE = "%d/smtp-password";
        };
        settings = {
          theme = "auto";
          server.address = "tcp://127.0.0.1:30091/";
          # Scraped by VictoriaMetrics (monitoring.nix).
          telemetry.metrics = {
            enabled = true;
            address = "tcp://127.0.0.1:9959/metrics";
          };
          session.cookies = [
            {
              inherit domain;
              authelia_url = "https://auth.${domain}";
            }
          ];
          storage.postgres = {
            address = "unix:///run/postgresql";
            database = instance.user;
            username = instance.user;
          };
          authentication_backend.ldap = {
            implementation = "lldap";
            address = "ldap://${settings.ldap_host}:${toString settings.ldap_port}";
            base_dn = settings.ldap_base_dn;
            # Member of lldap_password_manager, so password reset works.
            user = "uid=authelia,ou=people,${settings.ldap_base_dn}";
          };
          access_control.default_policy = "two_factor";
          notifier.smtp = {
            address = "submission://smtp.gmail.com:587";
            username = mail;
            sender = "Authelia <${mail}>";
          };
          totp.issuer = domain;
          # Only members of the lldap group of the same name get a token.
          identity_providers.oidc.authorization_policies =
            lib.genAttrs [ "incus-admins" "grafana-admins" ]
              (group: {
                default_policy = "deny";
                rules = [
                  {
                    policy = "two_factor";
                    subject = "group:${group}";
                  }
                ];
              });
          identity_providers.oidc.clients = [
            (
              client
              // {
                client_id = "nextcloud";
                client_name = "Nextcloud";
                client_secret = "$pbkdf2-sha512$310000$cBFeYIWq9Mwb4d9GAIFgmA$w5osBPce1zbsdzESQ9m2slfOKXDlfMe5A3fuRpIllEg9S2C1WAHHtSVKYaKMvtOZSJUOuqjpYrP//0KiXPBYEw";
                redirect_uris = [ "https://${config.services.nextcloud.hostName}/apps/user_oidc/code" ];
                scopes = [
                  "openid"
                  "profile"
                  "email"
                  "groups"
                ];
                grant_types = [ "authorization_code" ];
                token_endpoint_auth_method = "client_secret_post";
              }
            )
            (
              client
              // {
                client_id = "vaultwarden";
                client_name = "Vaultwarden";
                client_secret = "$pbkdf2-sha512$310000$.cOwOJTLHu/sbXBVdWFhBQ$xLhiBKW.U0qGSo8LOZcjxRpQ1mflt6BNJnj9TcFP0SYv6AnaqF9l6W3NQICywXlNtVhAw.GDDWfnQ2/qWUH98g";
                # Vaultwarden's domain is set in its config.json, not in Nix.
                redirect_uris = [ "https://bw.${domain}/identity/connect/oidc-signin" ];
                scopes = [
                  "openid"
                  "offline_access"
                  "profile"
                  "email"
                ];
                grant_types = [
                  "authorization_code"
                  "refresh_token"
                ];
                token_endpoint_auth_method = "client_secret_basic";
              }
            )
            (
              client
              // {
                client_id = "grafana";
                client_name = "Grafana";
                client_secret = "$pbkdf2-sha512$310000$0HBDxmm7a9Bj0N/GeP7dJA$zAIxsDy9ErHV8wVAg7gAsqMqaKMmY1N3cLpvVNr6sd.3K/appXbgbd3quxy09j1pfiiwS/z/.V9OJLTZ0P3l3w";
                authorization_policy = "grafana-admins";
                redirect_uris = [ "https://grafana.${domain}/login/generic_oauth" ];
                scopes = [
                  "openid"
                  "profile"
                  "email"
                  "groups"
                ];
                grant_types = [ "authorization_code" ];
                token_endpoint_auth_method = "client_secret_basic";
              }
            )
            (
              client
              // {
                client_id = "immich";
                client_name = "Immich";
                client_secret = "$pbkdf2-sha512$310000$htaANFZ5SYXY2eM3YoAqlQ$E2ajG0TIAiytUHZthBPHolT6GvXE0QUh.u/EnepV6rU4H9HaJ5lrNaMYElc4uu3h5yieJyUXAPobNZaSrYQvIg";
                redirect_uris = [
                  "https://photos.${domain}/auth/login"
                  "https://photos.${domain}/user-settings"
                  # Mobile app.
                  "app.immich:///oauth-callback"
                ];
                scopes = [
                  "openid"
                  "profile"
                  "email"
                ];
                grant_types = [ "authorization_code" ];
                token_endpoint_auth_method = "client_secret_basic";
              }
            )
            (
              client
              // {
                client_id = "forgejo";
                client_name = "Forgejo";
                client_secret = "$pbkdf2-sha512$310000$a51aB7HseH8zdUjLxJWZCA$CbmoKXXxeI8EqvR6WFIvJyCXdkYm5n9pR9ifdEbVqmYfYcu9Wjxrz65Yzy/Qrkyp7kg1/m9nlCBel0hx23akFg";
                redirect_uris = [ "https://forgejo.tail1edc7.ts.net/user/oauth2/authelia/callback" ];
                scopes = [
                  "openid"
                  "profile"
                  "email"
                  "groups"
                ];
                grant_types = [ "authorization_code" ];
                token_endpoint_auth_method = "client_secret_basic";
              }
            )
            # Public client per Authelia's Incus guide; Incus checks the JWT audience.
            {
              client_id = "incus";
              client_name = "Incus";
              public = true;
              authorization_policy = "incus-admins";
              require_pkce = false;
              redirect_uris = [ "https://incus.${domain}/oidc/callback" ];
              audience = [ "https://incus.${domain}" ];
              scopes = [
                "openid"
                "offline_access"
                "email"
                "profile"
              ];
              response_types = [ "code" ];
              grant_types = [
                "authorization_code"
                "refresh_token"
              ];
              access_token_signed_response_alg = "RS256";
              userinfo_signed_response_alg = "none";
              token_endpoint_auth_method = "none";
            }
          ];
        };
      };

      # The startup check fails when lldap is not listening yet.
      systemd.services.authelia-main.after = [ "lldap.service" ];
      systemd.services.authelia-main.wants = [ "lldap.service" ];
      systemd.services.authelia-main.serviceConfig.LoadCredential = [
        "ldap-password:${secrets.authelia-ldap-password.path}"
        "smtp-password:${secrets.authelia-smtp-password.path}"
      ];
    };
}
