# External monitor for megaware (dead-man's switch). Public at
# status.haru02w.eu.org, admin UI included (user choice): protected by a strong
# admin password (sops: uptime-kuma-admin-password) and the per-IP rate limit.
{
  den.aspects.home-proxy.nixos =
    let
      port = 3001;
    in
    {
      services.uptime-kuma = {
        enable = true;
        settings = {
          HOST = "127.0.0.1";
          PORT = toString port;
        };
      };

      services.nginx.virtualHosts."status.haru02w.eu.org" = {
        enableACME = true;
        forceSSL = true;
        locations."/" = {
          proxyPass = "http://127.0.0.1:${toString port}";
          proxyWebsockets = true;
          extraConfig = "limit_req zone=perip burst=40 nodelay;";
        };
      };
    };
}
