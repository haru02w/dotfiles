# Homelab state (2026-12-29)

What the Nix code does not show: state outside Nix, decisions and their reasons, procedures,
and open work. For ports, settings and schedules, read the modules.

## Outside Nix

- **megaware**: in its permanent place since 2026-12-29 (TrueNAS migration done). br0 gets its LAN IP
  from the router by DHCP (192.168.0.160).
- **rpool**: Fujitsu HSW was detached on 2026-12-28 (USB dropouts); the mirror has 2 disks.
- **Cloudflare**: tunnel routes live in the Zero Trust dashboard. Origins are HTTP, except Incus
  (HTTPS + No TLS Verify). Only `photos` bypasses the tunnel (DNS only, to home-proxy).
- **home-proxy**: Oracle Always Free E2.1.Micro, IP 157.151.28.217. Everything in OCI must stay
  Always Free. OpenTofu clone and state: megaware `~/infrastructure` (the zephyrus copy is stale).
- **Nextcloud**: apps come from the app store (not Nix); the OIDC provider and Office `wopi_url` are set with `occ`.
- **Uptime Kuma**: monitors and its admin user live in its database on home-proxy.
- **lldap**: users and groups live in its database (UI: `ssh -L 30170:localhost:30170 megaware`).
- **Claude Remote Control** (`claude-rc` user service): `~/workspace` was trusted by hand once (run `claude`
  there). Claude never saves trust for `$HOME`, so the service cannot start there. On a reinstall, trust
  `~/workspace` again before the service can start.
- **Grafana API**: service-account token `grafana-api-token` in `secrets/megaware.yaml`
  (account claude-automation, Admin, no expiry). Grafana has no other non-Authelia access.

## Decisions

- **Login**: every megaware service is Authelia-only. Break-glass: fix Authelia, or roll back a ZFS
  snapshot or a NixOS generation. Exceptions: lldap (Authelia's user store), home-proxy services
  (they must work when megaware is down, so never put them behind Authelia), and Vaultwarden (master
  password only since 2026-12-30: SSO added a second login; a YubiKey as 2FA comes later).
- **Secrets**: one sops file per host (`secrets/<host>.yaml`); `secrets/secrets.yaml` holds only the
  haru02w password. Recipients: personal age key (ssh-to-age of Bitwarden "haru02w ssh key") + host SSH key.
  Edit megaware secrets as root: `SOPS_AGE_KEY=$(ssh-to-age -private-key -i /etc/ssh/ssh_host_ed25519_key) sops ...`.
  home-proxy secrets can only be edited on home-proxy (or with the personal key).
- **rpool stays idle**: it only boots the system. All service state is on DATA. Accepted writes:
  tailscale state, the Nix store on deploys, sanoid snapshot metadata.
- **No memory caps** on the ZFS ARC and Immich ML: spikes go to the NVMe swap.
- **Alerts** go to ntfy only; email only for password resets. Monthly update reminder: first Saturday, 09:00.
  To update: `nix flake update`, then deploy megaware and home-proxy.
- **Snapshots**: 3 yearly (decided 2026-12-29). Deleted data stays until the oldest snapshot holding it
  expires (yearly: 3 years). To free space now, destroy those snapshots. Snapshots are no backup.
- **Remote Control** runs with `--dangerously-skip-permissions` (user decision): any session from the
  Claude account can run commands as haru02w, including passwordless `sudo`.
- **Immich search**: the first search after the model unloads takes ~6 s (accepted); warm ~0.35 s.
- **Tried and dropped** (do not retry without a new reason): Forgejo (removed 2026-12-28, user decision);
  Microsoft fonts in Nextcloud Office (system fonts do not reach Collabora's jails, the font-list route
  did not work; reverted).

## Open work

1. **Backups**: none exist. Include Nextcloud, Vaultwarden, PostgreSQL, Immich; an offline copy of the
   personal age key.
2. Move `photos` back behind the Cloudflare tunnel once Immich v4 (resumable uploads,
   PR immich-app/immich#22385) is in nixpkgs and the mobile app uses it; then drop
   `home-proxy/megaware-ingress.nix` and Immich's tailnet listen.
3. rpool needs a third disk again: add it as sys0 in `disko.nix`. Better: a bootable PCIe SATA card,
   to take the rpool disks off the USB adapters.
4. Check that sanoid prunes: after 2026-12-30 12:40, no dataset should keep more than 24 hourly snapshots.
5. **UPS** (needs a new cable): APC Back-UPS 1200VA (Brazilian BZ series) shows up as an FTDI USB-serial
   device (`0403:6001`), not as `051d` USB HID. The current cable drops the link (USB error -32). With a
   stable cable, use NUT `power.ups` standalone, driver `microsol-apc`, port
   `/dev/serial/by-id/usb-FTDI_...`, directives `ignorelb` and `override.battery.charge.low = 50` (shut
   down below 50%). Plug it into a rear motherboard port, not the hub of the rpool adapters.
