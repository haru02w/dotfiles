let
  # https://www.cloudflare.com/ips/ (2026-12-28)
  cloudflare = [
    "173.245.48.0/20"
    "103.21.244.0/22"
    "103.22.200.0/22"
    "103.31.4.0/22"
    "141.101.64.0/18"
    "108.162.192.0/18"
    "190.93.240.0/20"
    "188.114.96.0/20"
    "197.234.240.0/22"
    "198.41.128.0/17"
    "162.158.0.0/15"
    "104.16.0.0/13"
    "104.24.0.0/14"
    "172.64.0.0/13"
    "131.0.72.0/22"
    "2400:cb00::/32"
    "2606:4700::/32"
    "2803:f800::/32"
    "2405:b500::/32"
    "2405:8100::/32"
    "2a06:98c0::/29"
    "2c0f:f248::/32"
  ];
in
{
  den.aspects.home-proxy.nixos =
    { config, lib, ... }:
    {
      sops.secrets.tailscale-authkey = { };
      # Used only while logged out (first join, reinstall).
      services.tailscale.authKeyFile = config.sops.secrets.tailscale-authkey.path;

      networking.firewall.allowedTCPPorts = [
        80
        443
      ];
      services.nginx = {
        enable = true;
        recommendedTlsSettings = true;
        recommendedProxySettings = true;
        # Requests arrive through Cloudflare: take the visitor IP from it, then
        # rate-limit per visitor (vhosts add `limit_req zone=perip ...`).
        commonHttpConfig = ''
          ${lib.concatMapStrings (range: "set_real_ip_from ${range};\n") cloudflare}
          real_ip_header CF-Connecting-IP;
          limit_req_zone $binary_remote_addr zone=perip:10m rate=5r/s;
          limit_req_status 429;
        '';
        # Unknown hostnames would otherwise get the first vhost (ntfy).
        virtualHosts."_" = {
          default = true;
          rejectSSL = true;
          locations."/".return = "444";
        };
      };
      security.acme = {
        acceptTerms = true;
        defaults.email = "joaovictormillane@gmail.com";
      };
    };
}
