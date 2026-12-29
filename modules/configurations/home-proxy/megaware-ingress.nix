# Public entry for Immich, the one megaware app that cannot stay behind the
# Cloudflare tunnel: Immich 3.4 uploads whole files and Cloudflare caps requests at
# 100 MB. Its DNS record points here directly (Cloudflare "DNS only"); nginx forwards
# over the tailnet. Move it back behind the tunnel once Immich v4 resumable uploads
# work in the mobile app. No per-IP limit: the timeline makes many requests per page.
{
  den.aspects.home-proxy.nixos.services.nginx.virtualHosts."photos.haru02w.eu.org" = {
    enableACME = true;
    forceSSL = true;
    locations."/" = {
      # megaware.tail1edc7.ts.net. An IP, not the name: nginx resolves names at start,
      # and fails (taking down every vhost) if tailscale is not up yet.
      proxyPass = "http://100.92.176.64:30283";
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
}
