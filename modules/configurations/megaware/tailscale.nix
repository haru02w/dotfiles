# Subnet router + exit node; approve both in the Tailscale admin console.
{
  den.aspects.megaware.nixos =
    { config, ... }:
    {
      sops.secrets.tailscale-authkey = { };

      services.tailscale = {
        useRoutingFeatures = "server";
        # Used only while logged out (first join, reinstall).
        authKeyFile = config.sops.secrets.tailscale-authkey.path;
        extraSetFlags = [
          "--advertise-exit-node"
          "--advertise-routes=192.168.0.0/24"
        ];
      };
    };
}
