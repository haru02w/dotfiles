{
  den.aspects.home-proxy.nixos =
    { config, ... }:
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
      };
      security.acme = {
        acceptTerms = true;
        defaults.email = "joaovictormillane@gmail.com";
      };
    };
}
