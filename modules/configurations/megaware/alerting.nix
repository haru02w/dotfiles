# Alerts to ntfy on home-proxy, over the tailnet (not through Cloudflare):
#   vmalert (rules) -> Alertmanager -> ntfy topic "alerts"; ZED and smartd -> topic "zfs".
# Email is for password resets only, never for alerts.
{
  den.aspects.megaware.nixos =
    { config, pkgs, ... }:
    let
      # Tailnet IP of home-proxy: kept across node renames, changes only if it re-registers.
      ntfy = "http://100.109.250.48:2586";
      token = config.sops.secrets.ntfy-token.path;

      alert = name: expr: for: severity: summary: {
        alert = name;
        inherit expr for;
        labels.severity = severity;
        annotations.summary = summary;
      };
    in
    {
      sops.secrets.ntfy-token.restartUnits = [ "alertmanager.service" ];

      services.vmalert.instances.main = {
        enable = true;
        settings = {
          "datasource.url" = "http://127.0.0.1:8428";
          "notifier.url" = [ "http://127.0.0.1:9093" ];
          "httpListenAddr" = "127.0.0.1:8880";
          # Store alert state as ALERTS series (alert history on the home dashboard).
          "remoteWrite.url" = "http://127.0.0.1:8428";
        };
        rules.groups = [
          {
            name = "megaware";
            rules = [
              (alert "TargetDown" "up == 0" "5m" "warning" "{{ $labels.job }} metrics are unreachable")
              (alert "ZpoolNotOnline" ''node_zfs_zpool_state{state!="online"} > 0'' "1m" "critical"
                "ZFS pool {{ $labels.zpool }} is {{ $labels.state }}"
              )
              (alert "SmartUnhealthy" "smartctl_device_smart_status == 0" "0m" "critical"
                "SMART health check failed on {{ $labels.device }}"
              )
              (alert "SmartErrorsGrowing" "increase(smartctl_device_error_log_count[1h]) > 0" "0m" "warning"
                "New SMART errors logged on {{ $labels.device }}"
              )
              (alert "SmartSectorsGrowing"
                ''delta(smartctl_device_attribute{attribute_value_type="raw", attribute_name=~"Reallocated_Sector_Ct|Current_Pending_Sector|Offline_Uncorrectable|Reported_Uncorrect"}[1h]) > 0''
                "0m"
                "warning"
                "{{ $labels.attribute_name }} grew on {{ $labels.device }}"
              )
              (alert "DiskHot" ''smartctl_device_temperature{temperature_type="current"} > 55'' "10m" "warning"
                "{{ $labels.device }} is at {{ $value }} °C"
              )
              (alert "FilesystemAlmostFull"
                ''node_filesystem_avail_bytes{fstype=~"zfs|ext4|vfat"} / node_filesystem_size_bytes < 0.10''
                "15m"
                "warning"
                "{{ $labels.mountpoint }} has less than 10% free"
              )
              (alert "SystemdUnitFailed" ''node_systemd_unit_state{state="failed"} == 1'' "5m" "warning"
                "{{ $labels.name }} failed"
              )
              (alert "MemoryLow" "node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes < 0.05" "10m"
                "warning"
                "Less than 5% memory available"
              )
              (alert "TunnelDown" "cloudflared_tunnel_ha_connections < 1" "5m" "critical"
                "Cloudflare tunnel has no connections: public sites are down"
              )
              (alert "PostgresDown" "pg_up == 0" "2m" "critical" "PostgreSQL is down")
              (alert "LoginFailures" ''increase(authelia_authn{success="false"}[10m]) > 5'' "0m" "warning"
                "More than 5 failed Authelia logins in 10 minutes"
              )
              (alert "LoginBanned" ''increase(authelia_authn{banned="true"}[10m]) > 0'' "0m" "warning"
                "Authelia banned a user after repeated failures"
              )
            ];
          }
        ];
      };

      services.prometheus.alertmanager = {
        enable = true;
        listenAddress = "127.0.0.1";
        configuration = {
          route = {
            receiver = "ntfy";
            group_by = [ "alertname" ];
            repeat_interval = "12h";
          };
          receivers = [
            {
              name = "ntfy";
              webhook_configs = [
                {
                  url = "${ntfy}/alerts?template=alertmanager";
                  send_resolved = true;
                  http_config.authorization.credentials_file = "/run/credentials/alertmanager.service/ntfy-token";
                }
              ];
            }
          ];
        };
      };
      # Monthly reminder to update the system (first Saturday, 09:00).
      systemd.services.update-reminder = {
        serviceConfig.Type = "oneshot";
        script = ''
          ${pkgs.curl}/bin/curl -fsS -o /dev/null -H "Authorization: Bearer $(< ${token})" \
            -H "Title: Monthly update: megaware" -H "Tags: package" \
            -d "Time to update: cd ~/dotfiles && nix flake update, then deploy megaware and home-proxy." \
            ${ntfy}/alerts
        '';
      };
      systemd.timers.update-reminder = {
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnCalendar = "Sat *-*-01..07 09:00";
          Persistent = true;
        };
      };

      # Alertmanager is a DynamicUser: hand it the token as a systemd credential.
      systemd.services.alertmanager.serviceConfig.LoadCredential = [ "ntfy-token:${token}" ];

      services.zfs.zed.settings = {
        ZED_NTFY_URL = ntfy;
        ZED_NTFY_TOPIC = "zfs";
        # zed.rc is sourced by bash as root: read the token at runtime, keep it out of the store.
        ZED_NTFY_ACCESS_TOKEN = "$(cat ${token})";
        # Also report scrubs/resilvers that finished without errors.
        ZED_NOTIFY_VERBOSE = true;
      };

      # SMART self-tests: short daily at 03:00, long on the 15th at 01:00 (two weeks
      # away from the monthly scrub). Failures and worsening attributes go to ntfy.
      services.smartd = {
        enable = true;
        autodetect = false;
        # The built-in notifiers (mail/wall/x11) are off; smartd runs the ntfy script.
        notifications.wall.enable = false;
        defaults.monitored =
          let
            notify = pkgs.writeShellScript "smartd-ntfy" ''
              # smartd's PATH is empty: use a bash builtin to read the token.
              ${pkgs.curl}/bin/curl -fsS -o /dev/null -H "Authorization: Bearer $(< ${token})" \
                -H "Title: SMART: $SMARTD_DEVICESTRING" -H "Priority: high" -H "Tags: warning" \
                -d "$SMARTD_FULLMESSAGE" ${ntfy}/zfs
            '';
          in
          # The USB-attached rpool disks idle around 50 °C: warn at 55, alert at 60.
          "-a -o on -S on -s (S/../.././03|L/../15/./01) -W 4,55,60 -m <nomailer> -M exec ${notify}";
        # Explicit list: the USB card-reader slots would only produce errors.
        devices = map (id: { device = "/dev/disk/by-id/${id}"; }) [
          "ata-WDC_WD40PURZ-85TTDY0_WD-WCC7K1SLTPHF"
          "ata-WDC_WD40PURZ-85TTDY0_WD-WCC7K7AP4TT2"
          "ata-WDC_WD40PURZ-85TTDY0_WD-WCC7K3RLA0P7"
          "ata-WDC_WD40PURZ-85TTDY0_WD-WCC7K2JPLXLY"
          "ata-FUJITSU_MJA2160BH_G2_K95BT9926SR8"
          "ata-KINGSTON_SA400S37120G_50026B73800BE65D"
          "nvme-PUSKILL_SSD_128GB_AA000000000000000008"
        ];
      };
    };
}
