# Public entry for megaware apps that need large uploads. Their DNS records point
# here directly (Cloudflare "DNS only"), which avoids Cloudflare's 100 MB request
# limit; nginx forwards over the tailnet. No per-IP limit: sync clients and the
# Immich timeline make many requests; logins are guarded by Authelia/Nextcloud.
{
  den.aspects.home-proxy.nixos =
    let
      # megaware's tailnet IP.
      megaware = "100.92.176.64";
      vhost = port: {
        enableACME = true;
        forceSSL = true;
        locations."/" = {
          proxyPass = "http://${megaware}:${toString port}";
          proxyWebsockets = true;
          extraConfig = ''
            client_max_body_size 0;
            # Stream uploads and downloads instead of buffering them on this 1 GB VM.
            proxy_request_buffering off;
            proxy_buffering off;
            proxy_read_timeout 1h;
            proxy_send_timeout 1h;
          '';
        };
      };
    in
    {
      services.nginx.virtualHosts = {
        "cloud.haru02w.eu.org" = vhost 30027;
        "photos.haru02w.eu.org" = vhost 30283;
      };
    };
}
