# Grafana for VictoriaMetrics/VictoriaLogs (monitoring.nix), login through Authelia.
# Break-glass: /login?disableAutoLogin with user admin, password in sops.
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

      # grafana.com dashboards pinned by revision; ${DS_*} inputs point to VictoriaMetrics.
      # `fix`: jq filter adapting a dashboard to this setup (job names, exporter versions).
      replace =
        pairs:
        "walk(if type == \"string\" then ${
          lib.concatMapStringsSep " | " (p: "gsub(${builtins.toJSON p.from}; ${builtins.toJSON p.to})") pairs
        } else . end)";
      # Drop whole rows (with the panels under them) or single panels, by title.
      dropRows =
        titles:
        ''.panels |= (reduce .[] as $p ({keep: true, out: []}; (if $p.type == "row" then .keep = (${builtins.toJSON titles} | index($p.title) | not) else . end) | if .keep then .out += [$p] else . end) | .out)'';
      dropPanels =
        titles: ''.panels |= map(select(.title as $t | ${builtins.toJSON titles} | index($t) | not))'';

      # Dashboards written in Nix (_dashboards/). megaware is the Grafana home page.
      own =
        let
          d = import ./_dashboards/lib.nix { inherit lib; };
        in
        {
          megaware = import ./_dashboards/home.nix { inherit lib d; };
          immich = import ./_dashboards/immich.nix { inherit lib d; };
          logs = import ./_dashboards/logs.nix { inherit lib d; };
        };

      # Top level: the General folder. Details/: the drill-down dashboards.
      dashboards = pkgs.runCommand "grafana-dashboards" { nativeBuildInputs = [ pkgs.jq ]; } ''
        mkdir -p $out/Details
        ${lib.concatMapAttrsStringSep "\n" (
          name: v: "cp ${pkgs.writeText "${name}.json" (builtins.toJSON v)} $out/${name}.json"
        ) own}
        ${lib.concatMapStrings
          (
            d:
            let
              src = pkgs.fetchurl {
                url = "https://grafana.com/api/dashboards/${toString d.id}/revisions/${toString d.rev}/download";
                inherit (d) hash;
              };
            in
            ''
              sed -E 's/\$\{DS_[A-Z_]+\}/victoriametrics/g' ${src} | jq ${
                lib.escapeShellArg (d.fix or ".")
              } > $out/${d.folder or "Details"}/${d.name}.json
            ''
          )
          [
            {
              name = "node-exporter-full";
              id = 1860;
              rev = 46;
              hash = "sha256-5Y3cXcU11MkB+U2pZIvD49Wue2946Y4YW86LKJlhzqM=";
              # The home dashboard has CPU, memory and I/O over time; keep the drill-down rows.
              fix = dropRows [
                "Basic CPU / Mem / Net / Disk"
                "CPU / Memory / Net / Disk"
                "Memory Details"
                "Processes"
                "CPU & Scheduler"
                "Hardware & Time"
                "Systemd"
                "Network Sockstat"
                "Network Netstat"
                "Node Exporter"
              ];
            }
            {
              name = "zfs";
              id = 7845;
              rev = 4;
              hash = "sha256-zJD1o7oQY711mZqNUKjqKBixN88lAjXDAiWCpUEut9c=";
              # Hard-codes the scrape job name; ours is "node" (monitoring.nix). OpenZFS 2.x
              # dropped per-pool I/O kstats: sum the per-dataset counters instead, and drop
              # what has no replacement (I/O time, arc_other_size).
              fix = lib.concatStringsSep " | " [
                (replace [
                  # Both job="…" in panels and job=~"…" in the $node variable.
                  {
                    from = ''"node-exporter"'';
                    to = ''"node"'';
                  }
                ])
                ''walk(if type == "string" then gsub("irate\\(node_zfs_zpool_(?<op>reads|writes)(?<sel>\\{[^}]*\\})\\[5m\\]\\)"; "sum by (zpool) (irate(node_zfs_zpool_dataset_\(.op)\(.sel)[5m]))") else . end)''
                ''
                  def gone: (.targets // []) | any((.expr // "") | test("zpool_(rtime|wtime)"));
                  .panels |= map(select(gone | not) | if .targets then .targets |= map(select((.expr // "") | contains("arc_other_size") | not)) else . end)
                ''
              ];
            }
            {
              name = "smartctl";
              id = 22604;
              rev = 4;
              hash = "sha256-ah36BdFIcaprUz39hRzuYVzfp3diEBckmalMaOls5kY=";
            }
            {
              name = "postgresql";
              id = 9628;
              rev = 8;
              hash = "sha256-UhusNAZbyt7fJV/DhFUK4FKOmnTpG0R15YO2r+nDnMc=";
              # Built for Kubernetes: its $namespace -> $release -> $instance chain reads
              # labels we do not have. Pick $instance from pg_up directly and drop the
              # release filter. PostgreSQL 17+ also moved checkpoint stats to pg_stat_checkpointer.
              # The Settings row only prints postgresql.conf values.
              fix = lib.concatStringsSep " | " [
                (dropRows [ "Settings" ])
                ''
                  .templating.list |= map(select(.name != "namespace" and .name != "release")
                    | if .name == "instance" then .query = "label_values(pg_up, instance)" | .definition = .query | .regex = "" else . end)
                ''
                (replace [
                  {
                    from = ''release="\$release",\s*'';
                    to = "";
                  }
                  {
                    from = '',\s*release="\$release"'';
                    to = "";
                  }
                  {
                    from = "pg_stat_bgwriter_buffers_checkpoint_total";
                    to = "pg_stat_checkpointer_buffers_written_total";
                  }
                  {
                    from = "pg_stat_bgwriter_checkpoint_sync_time_total";
                    to = "pg_stat_checkpointer_sync_time_total";
                  }
                  {
                    from = "pg_stat_bgwriter_checkpoint_write_time_total";
                    to = "pg_stat_checkpointer_write_time_total";
                  }
                ])
              ];
            }
            {
              name = "nextcloud";
              id = 20716;
              rev = 2;
              hash = "sha256-GDb84yQI/K8GeE2sjWCFPWox0q2eExmLbpU0pmUsGPU=";
              folder = ".";
              # One instance: drop the cross-instance row. Disk space is on the home
              # dashboard; scrape errors raise the TargetDown alert.
              fix = lib.concatStringsSep " | " [
                (dropRows [ "Environment Information" ])
                (dropPanels [
                  "Disk Space Left"
                  "Exporter Scrape Errors"
                ])
              ];
            }
            {
              name = "cloudflared";
              id = 17457;
              rev = 6;
              hash = "sha256-d7MstCOpekh1vsuVqk+kRqUxOavyYTK6bjAtplQajuU=";
            }
            {
              name = "incus";
              id = 19727;
              rev = 2;
              hash = "sha256-3+f11v3qfTmM6poCwjUAlQmyZNs9X0TwcCdxFTreyuQ=";
              # Drop the log panels: they query Loki (LogQL), which VictoriaLogs does not speak.
              fix = ''
                def metrics: (.targets // []) | all((.expr // "") | startswith("{") | not);
                .panels |= map(select(metrics) | if .panels then .panels |= map(select(metrics)) else . end)
              '';
            }
            {
              name = "victoriametrics";
              id = 10229;
              rev = 65;
              hash = "sha256-l5kyg/uobHQiEWoDnqaCVsd/ofjFEGKkOUQgL5iB15A=";
              # The nixpkgs build reports version="1.159.0", without the "victoria-metrics-"
              # prefix, git-describe form and short_version label the dashboard selects on.
              fix = lib.concatStringsSep " | " [
                (replace [
                  {
                    from = ''version=~"victoria-metrics-\.\*"'';
                    to = ''job="victoriametrics"'';
                  }
                  {
                    from = "short_version";
                    to = "version";
                  }
                ])
                ''.templating.list |= map(if .name == "version" then .regex = "" else . end)''
              ];
            }
          ]
        }
      '';
    in
    {
      sops.secrets =
        lib.genAttrs [ "grafana-admin-password" "grafana-secret-key" "grafana-oidc-secret" ]
          (_: {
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
          security = {
            admin_password = file secrets.grafana-admin-password;
            secret_key = file secrets.grafana-secret-key;
          };
          dashboards.default_home_dashboard_path = "${dashboards}/megaware.json";
          auth.oauth_auto_login = true;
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
            # Authelia only lets grafana-admins log in (policy in authelia.nix).
            role_attribute_path = "contains(groups[*], 'grafana-admins') && 'GrafanaAdmin' || 'Viewer'";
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
              options = {
                path = dashboards;
                foldersFromFilesStructure = true;
              };
            }
          ];
        };
      };
    };
}
