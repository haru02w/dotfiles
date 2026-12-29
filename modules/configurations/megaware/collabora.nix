# Nextcloud Office: Collabora Online, served under cloud.haru02w.eu.org (Nextcloud's
# nginx forwards its paths). /var/lib/cool is dataset DATA/services/collabora.
# Nextcloud side: app richdocuments (app store), wopi_url set with occ.
{
  den.aspects.megaware.nixos =
    { config, ... }:
    let
      cloud = config.services.nextcloud.hostName;
      port = 30980;
      collabora = {
        proxyPass = "http://127.0.0.1:${toString port}";
        proxyWebsockets = true;
        extraConfig = "proxy_read_timeout 36000s;";
      };
    in
    {
      services.collabora-online = {
        enable = true;
        inherit port;
        settings = {
          server_name = cloud;
          # TLS ends at Cloudflare.
          ssl = {
            enable = false;
            termination = true;
          };
          logging.level = "warning";
          net = {
            proto = "IPv4";
            listen = "loopback";
            post_allow.host = [ "127\\.0\\.0\\.1" ];
          };
          # Authelia-only policy: no separate admin login.
          admin_console.enable = false;
          allowed_languages = "pt_BR en_US";
        };
        aliasGroups = [ { host = "https://${cloud}:443"; } ];
      };

      services.nginx.virtualHosts.${cloud}.locations = {
        "^~ /browser" = collabora;
        "^~ /hosting/discovery" = collabora;
        "^~ /hosting/capabilities" = collabora;
        "^~ /cool/" = collabora;
      };
    };
}
