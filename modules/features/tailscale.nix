{ lib, ... }:
{
  den.aspects.tailscale.nixos.services.tailscale = {
    enable = true;
    openFirewall = true;
    # Lets the host use exit nodes and subnet routes; routers set "server".
    useRoutingFeatures = lib.mkDefault "client";
  };
}
