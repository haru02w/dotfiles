# Grafana home page: is megaware healthy, and is anything filling up?
# Details live in the service dashboards and the "Details" folder.
{ lib, d }:
let
  inherit (d)
    q
    stat
    timeseries
    panel
    steps
    zeroIsGood
    upDown
    ;
  services = [
    "immich-server"
    "immich-machine-learning"
    "redis-immich"
    "phpfpm-nextcloud"
    "redis-nextcloud"
    "nginx"
    "vaultwarden"
    "authelia-main"
    "lldap"
    "postgresql"
    "cloudflared"
    "tailscaled"
    "incus"
    "grafana"
    "victoriametrics"
    "victorialogs"
    "vmalert-main"
    "alertmanager"
    "smartd"
    "zfs-zed"
    "container@forgejo"
  ];
  pool = name: ''zfs_pool_allocated_bytes{pool="${name}"} / zfs_pool_size_bytes{pool="${name}"}'';
in
d.dashboard {
  uid = "megaware";
  title = "megaware";
  panels = [
    (stat (
      {
        title = "Firing alerts";
        pos = [ 0 0 3 4 ];
        queries = [ (q ''count(ALERTS{alertstate="firing"}) or vector(0)'' "") ];
      }
      // zeroIsGood 1
    ))
    (stat (
      {
        title = "Failed units";
        pos = [ 3 0 3 4 ];
        queries = [ (q ''count(node_systemd_unit_state{state="failed"} == 1) or vector(0)'' "") ];
      }
      // zeroIsGood 1
    ))
    (stat (
      {
        title = "Metrics targets down";
        pos = [ 6 0 3 4 ];
        queries = [ (q "count(up == 0) or vector(0)" "") ];
      }
      // zeroIsGood 1
    ))
    (stat (
      {
        title = "DATA pool";
        pos = [ 9 0 3 4 ];
        queries = [ (q ''max(node_zfs_zpool_state{zpool="DATA", state="online"})'' "") ];
      }
      // upDown "Online" "Problem"
    ))
    (stat (
      {
        title = "rpool";
        pos = [ 12 0 3 4 ];
        queries = [ (q ''max(node_zfs_zpool_state{zpool="rpool", state="online"})'' "") ];
      }
      // upDown "Online" "Problem"
    ))
    (stat {
      title = "DATA used";
      pos = [ 15 0 3 4 ];
      unit = "percentunit";
      queries = [ (q (pool "DATA") "") ];
      defaults.thresholds = steps [
        [
          "green"
          null
        ]
        [
          "orange"
          0.8
        ]
        [
          "red"
          0.9
        ]
      ];
      options.colorMode = "background";
    })
    (stat {
      title = "DATA full in";
      description = "At the growth rate of the last 7 days.";
      pos = [ 18 0 3 4 ];
      unit = "s";
      queries = [
        (q ''zfs_pool_free_bytes{pool="DATA"} / (deriv(zfs_pool_allocated_bytes{pool="DATA"}[7d]) > 0)'' "")
      ];
      defaults.noValue = "Not growing";
    })
    (stat {
      title = "Uptime";
      pos = [ 21 0 3 4 ];
      unit = "s";
      queries = [ (q "time() - node_boot_time_seconds" "") ];
    })

    (timeseries {
      title = "Pool usage";
      pos = [ 0 4 8 8 ];
      unit = "percentunit";
      queries = [ (q "zfs_pool_allocated_bytes / zfs_pool_size_bytes" "{{pool}}") ];
      defaults = {
        min = 0;
        max = 1;
      };
    })
    (panel {
      type = "bargauge";
      title = "Space per dataset";
      description = "Includes snapshots and child datasets.";
      pos = [ 8 4 8 8 ];
      unit = "bytes";
      queries = [
        (
          q ''sort_desc(topk(12, zfs_dataset_used_bytes{dataset=~"DATA/(services|users)/[^/]+"}))'' "{{dataset}}"
          // {
            instant = true;
          }
        )
      ];
      defaults.color.mode = "continuous-BlYlRd";
      options = {
        orientation = "horizontal";
        displayMode = "gradient";
        reduceOptions.calcs = [ "lastNotNull" ];
      };
    })
    (timeseries {
      title = "Pool I/O";
      description = "rpool should stay near zero: only booting uses it.";
      pos = [ 16 4 8 8 ];
      unit = "Bps";
      queries = [
        (q "sum by (zpool) (rate(node_zfs_zpool_dataset_nread[$__rate_interval]))" "{{zpool}} read")
        (q "-sum by (zpool) (rate(node_zfs_zpool_dataset_nwritten[$__rate_interval]))" "{{zpool}} write")
      ];
    })

    (timeseries {
      title = "CPU";
      pos = [ 0 12 8 8 ];
      unit = "percentunit";
      queries = [
        (q ''1 - avg(rate(node_cpu_seconds_total{mode="idle"}[$__rate_interval]))'' "busy")
        (q ''avg(rate(node_cpu_seconds_total{mode="iowait"}[$__rate_interval]))'' "waiting for disk")
      ];
      defaults = {
        min = 0;
        max = 1;
      };
    })
    (timeseries {
      title = "Memory";
      description = "Linux counts the ZFS ARC as used memory; it shrinks when programs need RAM.";
      pos = [ 8 12 8 8 ];
      unit = "bytes";
      queries = [
        (q "node_memory_MemTotal_bytes - node_memory_MemAvailable_bytes - node_zfs_arc_size" "programs")
        (q "node_zfs_arc_size" "ZFS ARC")
        (q "node_memory_SwapTotal_bytes - node_memory_SwapFree_bytes" "swap used")
        (q "node_memory_MemTotal_bytes" "total")
      ];
    })
    (timeseries {
      title = "Disk temperature";
      pos = [ 16 12 8 8 ];
      unit = "celsius";
      queries = [
        (q ''smartctl_device_temperature{temperature_type="current"}'' "{{device}}")
      ];
      defaults.custom.thresholdsStyle.mode = "line";
      defaults.thresholds = steps [
        [
          "green"
          null
        ]
        [
          "red"
          55
        ]
      ];
    })

    (panel {
      type = "state-timeline";
      title = "Services";
      pos = [ 0 20 16 9 ];
      queries = [
        (q ''max by (name) (node_systemd_unit_state{state="active", name=~"(${lib.concatStringsSep "|" services})[.]service"})'' "{{name}}")
      ];
      inherit (upDown "Up" "Down") defaults;
      options = {
        showValue = "never";
        mergeValues = true;
        rowHeight = 0.8;
      };
    })
    (panel {
      type = "table";
      title = "Firing alerts";
      pos = [ 16 20 8 9 ];
      queries = [
        (
          q ''ALERTS{alertstate="firing"}'' ""
          // {
            instant = true;
            format = "table";
          }
        )
      ];
      defaults.noValue = "No alerts";
    }
    // {
      transformations = [
        {
          id = "organize";
          options.excludeByName = lib.genAttrs [ "Time" "Value" "__name__" "alertstate" "instance" ] (_: true);
        }
      ];
    })

    (panel {
      type = "timeseries";
      title = "Error log lines per service";
      pos = [ 0 29 8 10 ];
      datasource = d.vl;
      queries = [
        {
          expr = "${d.errorLogs} | stats by (_SYSTEMD_UNIT) count() errors";
          queryType = "statsRange";
          legendFormat = "{{_SYSTEMD_UNIT}}";
        }
      ];
      defaults.custom = {
        drawStyle = "bars";
        stacking.mode = "normal";
        fillOpacity = 80;
      };
    })
    (d.logs {
      title = "Error log lines";
      pos = [ 8 29 16 10 ];
      expr = d.errorLogs;
    })
  ];
}
