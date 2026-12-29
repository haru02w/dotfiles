# Nextcloud Office: Collabora Online, served under cloud.haru02w.eu.org (Nextcloud's
# nginx forwards its paths). /var/lib/cool is dataset DATA/services/collabora.
# Nextcloud side: app richdocuments (app store), wopi_url set with occ.
{
  den.aspects.megaware.nixos =
    { config, pkgs, ... }:
    let
      cloud = config.services.nextcloud.hostName;
      occ = "${config.services.nextcloud.occ}/bin/nextcloud-occ";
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
          # System fonts do not reach the document jails (/etc/fonts is a symlink
          # there); fonts come from Nextcloud Office's font list instead.
          remote_font_config.url = "https://${cloud}/apps/richdocuments/settings/fonts.json";
        };
        aliasGroups = [ { host = "https://${cloud}:443"; } ];
      };

      # Microsoft fonts (Arial, Times New Roman, Calibri, ...) into that font list.
      systemd.services.nextcloud-office-fonts = {
        wantedBy = [ "multi-user.target" ];
        after = [ "nextcloud-setup.service" ];
        requires = [ "nextcloud-setup.service" ];
        serviceConfig.Type = "oneshot";
        script = ''
          dir=${config.services.nextcloud.settings.datadirectory}/appdata_$(${occ} config:system:get instanceid)/richdocuments/fonts
          install -d -o nextcloud -g nextcloud "$dir"
          find ${pkgs.corefonts} ${pkgs.vista-fonts} -iname '*.tt[fc]' \
            -exec install -m 0640 -o nextcloud -g nextcloud -t "$dir" {} +
          ${occ} files:scan-app-data richdocuments
        '';
      };

      services.nginx.virtualHosts.${cloud}.locations = {
        "^~ /browser" = collabora;
        "^~ /hosting/discovery" = collabora;
        "^~ /hosting/capabilities" = collabora;
        "^~ /cool/" = collabora;
      };
    };
}
