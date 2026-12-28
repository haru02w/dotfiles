# Metrics (VictoriaMetrics) and logs (VictoriaLogs). Their state dirs are
# DATA/services/victoria{metrics,logs}, mounted at /var/lib/private/<name> (DynamicUser).
{
  den.aspects.megaware.nixos =
    { config, ... }:
    let
      exporters = config.services.prometheus.exporters;
      # In RAM: nothing writes to rpool.
      textfiles = "/run/node-exporter-textfiles";
      local = port: "127.0.0.1:${toString port}";
      job = job_name: port: {
        inherit job_name;
        static_configs = [ { targets = [ (local port) ]; } ];
      };
    in
    {
      services.victoriametrics = {
        enable = true;
        listenAddress = local 8428;
        retentionPeriod = "1y";
        prometheusConfig = {
          global.scrape_interval = "30s";
          scrape_configs = [
            (job "victoriametrics" 8428)
            (job "victorialogs" 9428)
            (job "node" exporters.node.port)
            (job "smartctl" exporters.smartctl.port)
            (job "postgres" exporters.postgres.port)
            (job "nextcloud" exporters.nextcloud.port)
            (job "authelia" 9959)
            (job "cloudflared" 20241)
            (job "immich-api" 30281)
            (job "immich-microservices" 30282)
            (
              job "incus" 8444
              // {
                scheme = "https";
                metrics_path = "/1.0/metrics";
                # Self-signed Incus certificate, loopback only.
                tls_config.insecure_skip_verify = true;
              }
            )
          ];
        };
      };

      services.victorialogs = {
        enable = true;
        listenAddress = local 9428;
        extraOptions = [ "-retentionPeriod=90d" ];
      };
      services.journald.upload = {
        enable = true;
        settings.Upload.URL = "http://${local 9428}/insert/journald";
      };
      systemd.services.systemd-journal-upload = {
        after = [ "victorialogs.service" ];
        wants = [ "victorialogs.service" ];
        # Keep the upload cursor in RAM like the journal itself (no rpool writes).
        serviceConfig = {
          RuntimeDirectory = "systemd-journal-upload";
          ExecStart = [
            ""
            "${config.systemd.package}/lib/systemd/systemd-journal-upload --save-state=/run/systemd-journal-upload/state"
          ];
        };
      };
      # Logs live in VictoriaLogs (DATA); the journal is only a RAM buffer before upload.
      services.journald.settings.Journal = {
        Storage = "volatile";
        RuntimeMaxUse = "256M";
      };

      services.prometheus.exporters = {
        node = {
          enable = true;
          listenAddress = "127.0.0.1";
          # Beyond the defaults: what the "Node Exporter Full" dashboard queries.
          enabledCollectors = [
            "systemd"
            "processes"
            "interrupts"
            "tcpstat"
            "textfile"
          ];
          extraFlags = [ "--collector.textfile.directory=${textfiles}" ];
        };
        smartctl = {
          enable = true;
          listenAddress = "127.0.0.1";
          # Not the Kingston SA400 (rpool, USB): it reports attribute 246 twice,
          # which makes the exporter fail the whole scrape.
          devices = map (id: "/dev/disk/by-id/${id}") [
            # DATA (raidz1)
            "ata-WDC_WD40PURZ-85TTDY0_WD-WCC7K1SLTPHF"
            "ata-WDC_WD40PURZ-85TTDY0_WD-WCC7K7AP4TT2"
            "ata-WDC_WD40PURZ-85TTDY0_WD-WCC7K3RLA0P7"
            "ata-WDC_WD40PURZ-85TTDY0_WD-WCC7K2JPLXLY"
            # rpool (3-way mirror with the Kingston)
            "ata-FUJITSU_MJA2160BH_G2_K95BT9826HSW"
            "ata-FUJITSU_MJA2160BH_G2_K95BT9926SR8"
            # DATA L2ARC + swap (nvme.nix).
            "nvme-PUSKILL_SSD_128GB_AA000000000000000008"
          ];
        };
        postgres = {
          enable = true;
          listenAddress = "127.0.0.1";
          runAsLocalSuperUser = true;
          # Off by default; the PostgreSQL dashboard needs them (checkpointer: PG 17+).
          extraFlags = [
            "--collector.stat_checkpointer"
            "--collector.postmaster"
          ];
        };
        nextcloud = {
          enable = true;
          listenAddress = "127.0.0.1";
          url = "http://127.0.0.1:30027";
          # Must match `occ config:app:get serverinfo token`.
          tokenFile = config.sops.secrets.nextcloud-serverinfo-token.path;
          # Installed apps and available updates (Nextcloud dashboard).
          extraFlags = [ "--enable-info-apps" ];
        };
      };
      # Pool capacity and per-dataset space (with snapshots): node_exporter's ZFS
      # collector has neither. Read by the textfile collector.
      systemd.tmpfiles.rules = [ "d ${textfiles} 0755 root root -" ];
      systemd.services.zfs-metrics = {
        path = [ config.boot.zfs.package ];
        serviceConfig.Type = "oneshot";
        script = ''
          {
            zpool list -Hp -o name,size,alloc,free | while read -r pool size alloc free; do
              echo "zfs_pool_size_bytes{pool=\"$pool\"} $size"
              echo "zfs_pool_allocated_bytes{pool=\"$pool\"} $alloc"
              echo "zfs_pool_free_bytes{pool=\"$pool\"} $free"
            done
            zfs list -Hp -t filesystem -o name,used,usedbysnapshots | while read -r dataset used snapshots; do
              echo "zfs_dataset_used_bytes{dataset=\"$dataset\"} $used"
              echo "zfs_dataset_snapshots_bytes{dataset=\"$dataset\"} $snapshots"
            done
          } > ${textfiles}/zfs.prom.tmp
          mv ${textfiles}/zfs.prom.tmp ${textfiles}/zfs.prom
        '';
      };
      systemd.timers.zfs-metrics = {
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnBootSec = "1m";
          OnUnitActiveSec = "1m";
        };
      };

      sops.secrets.nextcloud-serverinfo-token = {
        owner = "nextcloud-exporter";
        restartUnits = [ "prometheus-nextcloud-exporter.service" ];
      };
    };
}
