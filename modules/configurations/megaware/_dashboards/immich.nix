# Immich, from its built-in metrics (immich.nix, scraped in monitoring.nix).
# Storage and database size are on the home dashboard.
# Immich puts the queue or job in the metric name (immich_queues_<queue>_active,
# immich_jobs_<job>_<status>), so queries match __name__ and extract labels from it.
{ lib, d }:
let
  inherit (d)
    q
    stat
    timeseries
    upDown
    zeroIsGood
    ;
  # fn: rate or increase. keep_metric_names (MetricsQL) keeps __name__ for label_replace.
  fromName =
    fn: window: label: regex:
    ''label_replace(${fn}({__name__=~"${regex}"}[${window}]) keep_metric_names, "${label}", "$1", "__name__", "${regex}")'';
  jobs =
    fn: window: status:
    ''label_replace(${fromName fn window "task" "immich_jobs_(.+)_${status}(_total)?"}, "status", "${status}", "", "")'';
  repoCalls = part: fromName "rate" "$__rate_interval" "call" "immich_(.+_repository_.+)_duration_${part}";
  unitStat =
    x: title: unit:
    stat (
      {
        inherit title;
        pos = [ x 0 5 4 ];
        queries = [ (q (d.unitActive unit) "") ];
      }
      // upDown "Up" "Down"
    );
in
d.dashboard {
  uid = "immich";
  title = "Immich";
  panels = [
    (unitStat 0 "Server" "immich-server")
    (unitStat 5 "Machine learning" "immich-machine-learning")
    (unitStat 10 "Redis" "redis-immich")
    (stat {
      title = "Users";
      pos = [ 15 0 4 4 ];
      queries = [ (q "max(immich_users_total)" "") ];
    })
    (stat (
      {
        title = "Failed jobs in range";
        pos = [ 19 0 5 4 ];
        queries = [ (q "sum(${jobs "increase" "$__range" "failed"}) or vector(0)" "") ];
      }
      // zeroIsGood 1
    ))

    (timeseries {
      title = "Running jobs per queue";
      pos = [ 0 4 12 8 ];
      queries = [
        (q "sum by (queue) (${fromName "last_over_time" "$__interval" "queue" "immich_queues_(.+)_active"})" "{{queue}}")
      ];
    })
    (timeseries {
      title = "Finished jobs per minute";
      pos = [ 12 4 12 8 ];
      queries = [
        (q "60 * sum by (task, status) (${
          lib.concatMapStringsSep " or " (jobs "rate" "$__rate_interval") [
            "success"
            "failed"
            "skipped"
          ]
        })" "{{task}} {{status}}")
      ];
    })

    (timeseries {
      title = "CPU";
      pos = [ 0 12 12 8 ];
      unit = "percentunit";
      queries = [ (q ''sum by (job) (process_cpu_utilization{job=~"immich-.+"})'' "{{job}}") ];
    })
    (timeseries {
      title = "Memory";
      pos = [ 12 12 12 8 ];
      unit = "bytes";
      queries = [ (q ''max by (job) (process_memory_usage{job=~"immich-.+"})'' "{{job}}") ];
    })

    (timeseries {
      title = "Slowest database calls (average)";
      pos = [ 0 20 12 8 ];
      unit = "ms";
      queries = [
        (q "topk_avg(10, sum by (call) (${repoCalls "sum"}) / sum by (call) (${repoCalls "count"}))" "{{call}}")
      ];
    })
    (timeseries {
      title = "Database calls per second";
      pos = [ 12 20 12 8 ];
      unit = "reqps";
      queries = [
        (q ''sum by (repository) (label_replace(${repoCalls "count"}, "repository", "$1", "call", "(.+)_repository_.+"))'' "{{repository}}")
      ];
    })

    (d.logs {
      title = "Warnings and errors";
      pos = [ 0 28 24 12 ];
      # Immich logs everything at journal priority 6; the level is only in the text.
      expr = ''_SYSTEMD_UNIT:in("immich-server.service", "immich-machine-learning.service") (ERROR OR WARN OR WARNING)'';
    })
  ];
}
