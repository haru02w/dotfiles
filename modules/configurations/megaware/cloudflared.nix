# Remotely-managed tunnel: ingress rules live in the Cloudflare Zero Trust dashboard.
{
  den.aspects.megaware.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      sops.secrets.cloudflared-token.restartUnits = [ "cloudflared.service" ];

      systemd.services.cloudflared = {
        wantedBy = [ "multi-user.target" ];
        after = [ "network-online.target" ];
        wants = [ "network-online.target" ];
        serviceConfig = {
          ExecStart = "${lib.getExe pkgs.cloudflared} tunnel --no-autoupdate --metrics 127.0.0.1:20241 run --token-file %d/token";
          LoadCredential = "token:${config.sops.secrets.cloudflared-token.path}";
          DynamicUser = true;
          Restart = "always";
        };
      };
    };
}
