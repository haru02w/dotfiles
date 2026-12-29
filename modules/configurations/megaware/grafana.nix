# Grafana for VictoriaMetrics/VictoriaLogs (monitoring.nix), login only through Authelia.
# Dashboards are the JSON files in ./dashboards (Details/ is a folder). To change one:
# edit it in Grafana, Export > Save to file, replace the file here, deploy.
{
  den.aspects.megaware.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (config.sops) secrets;
      domain = "grafana.haru02w.eu.org";
      auth = "https://auth.haru02w.eu.org/api/oidc";
      file = secret: "$__file{${secret.path}}";
    in
    {
      sops.secrets = lib.genAttrs [ "grafana-secret-key" "grafana-oidc-secret" ] (_: {
        owner = "grafana";
        restartUnits = [ "grafana.service" ];
      });

      services.postgresql = {
        ensureDatabases = [ "grafana" ];
        ensureUsers = [
          {
            name = "grafana";
            ensureDBOwnership = true;
          }
        ];
      };

      services.grafana = {
        enable = true;
        # Dataset DATA/services/grafana: nothing but booting writes to rpool.
        dataDir = "/data/services/grafana";
        declarativePlugins = with pkgs.grafanaPlugins; [
          # Not built in since Grafana 13; the VictoriaMetrics datasource uses it.
          prometheus
          victoriametrics-logs-datasource
        ];
        settings = {
          server = {
            http_addr = "127.0.0.1";
            http_port = 30300;
            inherit domain;
            root_url = "https://${domain}/";
          };
          database = {
            type = "postgres";
            host = "/run/postgresql";
            name = "grafana";
            user = "grafana";
          };
          security.secret_key = file secrets.grafana-secret-key;
          dashboards.default_home_dashboard_path = "${./dashboards}/megaware.json";
          # No local logins (no admin password): Authelia only.
          auth = {
            disable_login_form = true;
            oauth_auto_login = true;
          };
          "auth.basic".enabled = false;
          "auth.generic_oauth" = {
            enabled = true;
            name = "Authelia";
            icon = "signin";
            client_id = "grafana";
            client_secret = file secrets.grafana-oidc-secret;
            scopes = "openid profile email groups";
            empty_scopes = false;
            auth_url = "${auth}/authorization";
            token_url = "${auth}/token";
            api_url = "${auth}/userinfo";
            login_attribute_path = "preferred_username";
            groups_attribute_path = "groups";
            name_attribute_path = "name";
            use_pkce = true;
            # Authelia only lets grafana-admins log in (policy in authelia.nix). No
            # fallback role: the ID token has no groups, and a fallback there would
            # stop Grafana from reading the groups from userinfo.
            role_attribute_path = "contains(groups[*], 'grafana-admins') && 'GrafanaAdmin'";
            allow_assign_grafana_admin = true;
          };
        };
        provision = {
          enable = true;
          datasources.settings.datasources = [
            {
              name = "VictoriaMetrics";
              type = "prometheus";
              uid = "victoriametrics";
              url = "http://127.0.0.1:8428";
              isDefault = true;
            }
            {
              name = "VictoriaLogs";
              type = "victoriametrics-logs-datasource";
              uid = "victorialogs";
              url = "http://127.0.0.1:9428";
            }
          ];
          dashboards.settings.providers = [
            {
              name = "megaware";
              allowUiUpdates = true;
              options = {
                path = ./dashboards;
                foldersFromFilesStructure = true;
              };
            }
          ];
        };
      };
    };
}
