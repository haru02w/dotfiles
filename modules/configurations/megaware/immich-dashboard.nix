# Grafana dashboard for Immich, from its built-in metrics (immich.nix, scraped in
# monitoring.nix) plus systemd, ZFS dataset, PostgreSQL and journal data.
# Immich puts the queue or job in the metric name (immich_queues_<queue>_active,
# immich_jobs_<job>_<status>), so queries match __name__ and extract labels from it.
{
  den.aspects.megaware.nixos =
    { pkgs, ... }:
    let
      vm = {
        type = "prometheus";
        uid = "victoriametrics";
      };
      unitUp = unit: ''max(node_systemd_unit_state{name="${unit}.service", state="active"})'';
      used = mp: ''node_filesystem_size_bytes{mountpoint="${mp}"} - node_filesystem_avail_bytes{mountpoint="${mp}"}'';
      # fn: rate or increase. keep_metric_names (MetricsQL) keeps __name__ for label_replace.
      fromName =
        fn: window: label: regex:
        ''label_replace(${fn}({__name__=~"${regex}"}[${window}]) keep_metric_names, "${label}", "$1", "__name__", "${regex}")'';
      jobs =
        fn: window: status:
        ''label_replace(${fromName fn window "task" "immich_jobs_(.+)_${status}(_total)?"}, "status", "${status}", "", "")'';
      repoCalls = part: fromName "rate" "$__rate_interval" "call" "immich_(.+_repository_.+)_duration_${part}";

      target = expr: legend: {
        datasource = vm;
        inherit expr;
        legendFormat = legend;
        refId = "A";
      };
      panel = type: title: gridPos: unit: targets: extra: {
        inherit
          type
          title
          gridPos
          targets
          ;
        datasource = vm;
        fieldConfig = {
          defaults = {
            inherit unit;
          }
          // (extra.defaults or { });
          overrides = [ ];
        };
        options = extra.options or { };
      };
      stat =
        x: title: unit: expr: extra:
        panel "stat" title {
          inherit x;
          y = 0;
          w = 3;
          h = 4;
        } unit [ (target expr "") ] extra;
      series =
        x: y: title: unit: targets:
        panel "timeseries" title {
          inherit x y;
          w = 12;
          h = 8;
        } unit targets { };

      upDown = {
        defaults = {
          color.mode = "fixed";
          mappings = [
            {
              type = "value";
              options = {
                "0" = {
                  text = "Down";
                  color = "red";
                };
                "1" = {
                  text = "Up";
                  color = "green";
                };
              };
            }
          ];
        };
        options.colorMode = "background";
      };
      redFromOne = {
        defaults.thresholds = {
          mode = "absolute";
          steps = [
            {
              color = "green";
              value = null;
            }
            {
              color = "red";
              value = 1;
            }
          ];
        };
        options.colorMode = "background";
      };

      dashboard = {
        uid = "immich";
        title = "Immich";
        tags = [ "immich" ];
        timezone = "browser";
        refresh = "1m";
        schemaVersion = 39;
        time = {
          from = "now-24h";
          to = "now";
        };
        panels = [
          (stat 0 "Server" "none" (unitUp "immich-server") upDown)
          (stat 3 "Machine learning" "none" (unitUp "immich-machine-learning") upDown)
          (stat 6 "Redis" "none" (unitUp "redis-immich") upDown)
          (stat 9 "Users" "none" "max(immich_users_total)" { })
          (stat 12 "Media" "bytes" (used "/data/services/immich") { })
          (stat 15 "Database" "bytes" ''pg_database_size_bytes{datname="immich"}'' { })
          (stat 18 "Model cache" "bytes" (used "/var/cache/immich") { })
          (stat 21 "Failed jobs in range" "none" "sum(${jobs "increase" "$__range" "failed"}) or vector(0)" redFromOne)

          (series 0 4 "Running jobs per queue" "none" [
            (target "sum by (queue) (${
              fromName "last_over_time" "$__interval" "queue" "immich_queues_(.+)_active"
            })" "{{queue}}")
          ])
          (series 12 4 "Finished jobs per minute" "none" [
            (target "60 * sum by (task, status) (${
              builtins.concatStringsSep " or " (
                map (jobs "rate" "$__rate_interval") [
                  "success"
                  "failed"
                  "skipped"
                ]
              )
            })" "{{task}} {{status}}")
          ])

          (series 0 12 "CPU" "percentunit" [
            (target ''sum by (job) (process_cpu_utilization{job=~"immich-.+"})'' "{{job}}")
          ])
          (series 12 12 "Memory" "bytes" [
            (target ''max by (job) (process_memory_usage{job=~"immich-.+"})'' "{{job}}")
          ])

          (series 0 20 "Slowest database calls (average)" "ms" [
            (target "topk_avg(10, sum by (call) (${repoCalls "sum"}) / sum by (call) (${repoCalls "count"}))" "{{call}}")
          ])
          (series 12 20 "Database calls per second" "reqps" [
            (target ''sum by (repository) (label_replace(${repoCalls "count"}, "repository", "$1", "call", "(.+)_repository_.+"))'' "{{repository}}")
            (target ''sum(pg_stat_activity_count{datname="immich", state="active"})'' "active connections" // { refId = "B"; })
          ])

          (series 0 28 "Storage used" "bytes" [
            (target (used "/data/services/immich") "media")
            (target ''pg_database_size_bytes{datname="immich"}'' "database" // { refId = "B"; })
            (target (used "/var/cache/immich") "model cache" // { refId = "C"; })
            (target (used "/var/lib/redis-immich") "redis" // { refId = "D"; })
          ])
          (series 12 28 "Media growth per day" "bytes" [
            (target "deriv((${used "/data/services/immich"})[1h]) * 86400" "media")
          ])

          {
            type = "logs";
            title = "Warnings and errors";
            gridPos = {
              x = 0;
              y = 36;
              w = 24;
              h = 12;
            };
            datasource = {
              type = "victoriametrics-logs-datasource";
              uid = "victorialogs";
            };
            targets = [
              {
                refId = "A";
                queryType = "instant";
                # Immich logs everything at journal priority 6; the level is only in the text.
                expr = ''_SYSTEMD_UNIT:in("immich-server.service", "immich-machine-learning.service") (ERROR OR WARN OR WARNING)'';
              }
            ];
            options = {
              sortOrder = "Descending";
              wrapLogMessage = true;
            };
          }
        ];
      };
    in
    {
      services.grafana.provision.dashboards.settings.providers = [
        {
          name = "immich";
          options.path = pkgs.writeTextDir "immich.json" (builtins.toJSON dashboard);
        }
      ];
    };
}
