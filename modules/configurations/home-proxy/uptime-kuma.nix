# External monitor for megaware (dead-man's switch). Localhost only: the first
# visitor of a fresh Uptime Kuma creates its admin account.
{
  den.aspects.home-proxy.nixos.services.uptime-kuma = {
    enable = true;
    settings = {
      HOST = "127.0.0.1";
      PORT = "3001";
    };
  };
}
