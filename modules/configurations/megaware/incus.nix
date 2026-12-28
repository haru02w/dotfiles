# Incus on the DATA pool. Web UI via the tunnel, login through Authelia.
# Every OIDC user is a full Incus admin: Authelia issues tokens only to group incus-admins.
{ lib, ... }:
{
  den.aspects.megaware.nixos =
    { pkgs, ... }:
    {
      # Incus needs nftables; Docker's iptables rules do not survive a firewall reload with it.
      virtualisation.docker.enable = lib.mkForce false;
      networking.nftables.enable = true;

      virtualisation.incus = {
        enable = true;
        package = pkgs.incus-lts;
        ui.enable = true;
        preseed = {
          config = {
            "core.https_address" = "127.0.0.1:30443";
            "oidc.issuer" = "https://auth.haru02w.eu.org";
            "oidc.client.id" = "incus";
            "oidc.audience" = "https://incus.haru02w.eu.org";
          };
          storage_pools = [
            {
              name = "default";
              driver = "zfs";
              config.source = "DATA/incus";
            }
          ];
          profiles = [
            {
              name = "default";
              devices.root = {
                path = "/";
                pool = "default";
                type = "disk";
              };
            }
          ];
        };
      };

      users.users.haru02w.extraGroups = [ "incus-admin" ];
    };
}
