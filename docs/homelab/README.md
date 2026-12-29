# Homelab state (2026-12-29)

Summary of the megaware / home-proxy build-out, to continue later.
Config lives in this repo (den framework); this file records decisions and open work.

## Hosts

- **megaware** (home server, control center): NixOS 26.11 stable + LTS kernel (`stable-channel` aspect).
  In its permanent place since 2026-12-29 (TrueNAS migration done); br0 gets its LAN IP by DHCP (192.168.0.160).
  - rpool: 2-way ZFS mirror (Fujitsu SR8 160G + Kingston 120G, USB), boot only. Must stay idle. Fujitsu HSW detached 2026-12-28 (USB dropouts).
  - DATA: 4x4TB raidz1 (`/data`). All service state lives here.
  - Puskill NVMe: p1 32G swap (prio 1, below zram), p2 L2ARC for DATA (`nvme.nix`).
  - ZFS ARC and Immich ML have no memory cap (user decision): spikes go to swap. `l2arc_noprefetch=0` (`zfs.nix`).
- **home-proxy**: Oracle Always Free E2.1.Micro VPS, NixOS 26.11, IP 157.151.28.217.
  - Deploy from megaware: `nixos-rebuild switch --flake .#home-proxy --target-host root@157.151.28.217`.
  - OCI managed with OpenTofu: canonical clone + state on megaware `~/infrastructure` (zephyrus copy is stale).
  - Everything in OCI must stay Always Free.

## Services (megaware)

| Service | Port (127.0.0.1) | Public | Notes |
|---|---|---|---|
| Vaultwarden | 30032 | bw (tunnel) | config.json overrides env: SSO only (`sso_only`), no admin token, so `/admin` is off |
| Nextcloud 35 | 30027 | cloud (tunnel) | Authelia only (`hide_login_form`, `token_auth_enforced`); Nextcloud Office = Collabora (`collabora.nix`, 30980, served under cloud/browser,/hosting,/cool); web chunk size 50 MiB (Cloudflare 100 MB limit); store apps re-added by user |
| Authelia | 30091 | auth (tunnel) | OIDC for Nextcloud, Vaultwarden, Immich, Grafana, Incus; users in lldap |
| lldap | 30389/30170 | no | UI via `ssh -L 30170:localhost:30170 megaware` |
| Grafana | 30300 | grafana (tunnel) | dataDir on DATA; dashboards are JSON files (see Grafana below) |
| Incus (LTS) | 30443 (TLS) | incus (tunnel, HTTPS+NoTLSVerify) | pool DATA/incus, LAN bridge br0, OIDC gated to lldap group incus-admins |
| Immich 3.4 | 30283 | photos (home-proxy, DNS only) | see Immich section |
| VictoriaMetrics/Logs | 8428/9428 | no | metrics 1y, logs 90d |
| Postgres 18 | socket | no | shared by all services, VectorChord for Immich; dataset recordsize=16K, lz4, `full_page_writes` off |

Cloudflare tunnel origins are HTTP (exception: Incus, TLS only). Only `photos` bypasses the tunnel.

## Key decisions

- **Login**: every megaware service is Authelia-only (no local or admin logins; break-glass = fix Authelia, roll back a ZFS snapshot or NixOS generation). Exceptions: lldap (Authelia's user store) and home-proxy services (must work when megaware is down).
- **Secrets**: per host. `secrets/secrets.yaml` = only haru02w password; `secrets/<host>.yaml`.
  Recipients: personal age key + host SSH key. Personal key = ssh-to-age of Bitwarden "haru02w ssh key".
  Edit megaware secrets as root: `SOPS_AGE_KEY=$(ssh-to-age -private-key -i /etc/ssh/ssh_host_ed25519_key) sops ...`.
  home-proxy secrets can only be edited on home-proxy (or with the personal key).
- **rpool idle**: /tmp, /var/tmp = DATA/system/*; redis-immich, grafana, immich-ml-cache, victoria* on DATA;
  journald volatile (logs go to VictoriaLogs); nginx access log via syslog. Exceptions: tailscale state, Nix store on deploys.
- **Alerts**: vmalert -> Alertmanager -> ntfy (home-proxy, tailnet IP 100.109.250.48), topics alerts/zfs/uptime.
  ZED and smartd also post to ntfy `zfs`. Email only for password resets.
  Update reminder: first Saturday of each month at 09:00 on topic `alerts` (`update-reminder` timer); update with `nix flake update`, deploy both hosts.
- **Snapshots**: sanoid (`snapshots.nix`) DATA: 24h/14d/8w/12m/3y (3 yearly: decided 2026-12-29); rpool system: 7d/4w/3m. Excludes victoria*, immich-ml-cache, collabora, DATA/incus.
  Deleted data stays until the oldest snapshot holding it expires (the yearly one: 3 years). To free space now, destroy those snapshots.
- **SMART**: smartd short daily 03:00, long 15th 01:00 (scrub runs monthly on the 1st).
- **Grafana**: home page = `megaware` dashboard (health, capacity, errors). General: megaware, Immich, Nextcloud, Logs.
  Dashboards are JSON files in `megaware/dashboards/` (edit in Grafana, export, replace the file). Login only via Authelia (no local admin).
  Pool/dataset capacity comes from the `zfs-metrics` timer (textfile collector, `/run`). Ad-hoc log queries: Explore → VictoriaLogs.
  API: service-account token `grafana-api-token` in `secrets/megaware.yaml` (account claude-automation, Admin, no expiry).
- **Tailscale**: aspect on all headless hosts; megaware advertises 192.168.0.0/24 + exit node.
- **Immich**: model ViT-B-32-SigLIP2-256 (multilingual PT/EN); ML one thread per model, no MemoryMax, TTL 120s.
  First search after idle ~6s (accepted), warm ~0.35s. Nextcloud photos imported per user and deleted from Nextcloud.
- **Tried and dropped** (do not retry without a new reason): Forgejo (removed 2026-12-28, user decision);
  Microsoft fonts in Nextcloud Office (system fonts do not reach Collabora's jails, the font-list route did not work; reverted).

## Open work

1. **Backups** (user TODO): none exist. Include Nextcloud, Vaultwarden, Postgres, Immich; offline copy of the personal age key.
2. Move `photos` back behind the Cloudflare tunnel once Immich v4 (resumable uploads, PR immich-app/immich#22385)
   is in nixpkgs and the mobile app uses it; then drop `home-proxy/megaware-ingress.nix` and Immich's tailnet listen.
4. rpool lost its third disk (Fujitsu HSW, detached 2026-12-28): add a replacement as sys0 in `disko.nix` to get back to 3 copies.
5. Verify sanoid pruning after 24h; Uptime Kuma admin password in `secrets/home-proxy.yaml`.
6. **UPS** (needs a new cable): APC Back-UPS 1200VA (Brazilian BZ series) shows up as an FTDI USB-serial device
   (`0403:6001`), not as `051d` USB HID. The current cable drops the link (USB error -32). With a stable cable, use NUT
   `power.ups` standalone, driver `microsol-apc`, port `/dev/serial/by-id/usb-FTDI_...`, directives `ignorelb` and
   `override.battery.charge.low = 50` (shut down below 50%). Plug it into a rear motherboard port, not the hub of the rpool adapters.
