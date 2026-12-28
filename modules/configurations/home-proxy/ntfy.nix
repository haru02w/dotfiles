# Push notifications (Android app). Users, access and tokens are declared in
# the sops secret ntfy-env (NTFY_AUTH_USERS/ACCESS/TOKENS).
{
  den.aspects.home-proxy.nixos =
    { config, ... }:
    let
      domain = "ntfy.haru02w.eu.org";
      port = 2586;
    in
    {
      sops.secrets.ntfy-env.restartUnits = [ "ntfy-sh.service" ];

      services.ntfy-sh = {
        enable = true;
        environmentFile = config.sops.secrets.ntfy-env.path;
        settings = {
          base-url = "https://${domain}";
          listen-http = ":${toString port}";
          behind-proxy = true;
          auth-default-access = "deny-all";
          enable-login = true;
        };
      };

      # megaware publishes over the tailnet, so alerts do not depend on Cloudflare.
      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ port ];

      services.nginx.virtualHosts.${domain} = {
        enableACME = true;
        forceSSL = true;
        locations."/" = {
          proxyPass = "http://127.0.0.1:${toString port}";
          proxyWebsockets = true;
          extraConfig = ''
            limit_req zone=perip burst=40 nodelay;
            # Subscriptions are long-lived streams.
            proxy_buffering off;
            proxy_read_timeout 3m;
          '';
        };
      };
    };
}
