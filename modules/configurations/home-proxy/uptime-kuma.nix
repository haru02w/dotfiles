# External monitor for megaware (dead-man's switch). The app listens on
# localhost; status.haru02w.eu.org exposes only the public "megaware" status
# page. Admin UI: ssh -L 3001:127.0.0.1:3001 root@157.151.28.217
{
  den.aspects.home-proxy.nixos =
    let
      port = 3001;
      proxy.proxyPass = "http://127.0.0.1:${toString port}";
    in
    {
      services.uptime-kuma = {
        enable = true;
        settings = {
          HOST = "127.0.0.1";
          PORT = toString port;
        };
      };

      # Allowlist: status pages do not use socket.io, so the admin UI stays unreachable.
      services.nginx.virtualHosts."status.haru02w.eu.org" = {
        enableACME = true;
        forceSSL = true;
        locations = {
          # "/" shows the page mapped to this domain (domainNameList).
          "= /" = proxy;
          "= /api/entry-page" = proxy;
          "/status/" = proxy;
          "/api/status-page/" = proxy;
          "/assets/" = proxy;
          "~ ^/(favicon\\.ico|icon\\.svg|icon\\.png|icon-(192x192|512x512)\\.png|apple-touch-icon\\.png|manifest\\.json|serviceWorker\\.js)$" =
            proxy;
          "/".return = "404";
        };
      };
    };
}
