# Public git over SSH for Forgejo (megaware/forgejo.nix): the Cloudflare tunnel
# carries only HTTP. git-ssh.haru02w.eu.org points here (Cloudflare "DNS only");
# nginx forwards TCP over the tailnet and tells Forgejo the client address
# (PROXY protocol). Only Forgejo's SSH server is exposed, not megaware's sshd.
{
  den.aspects.home-proxy.nixos = {
    networking.firewall.allowedTCPPorts = [ 2222 ];
    services.nginx.streamConfig = ''
      limit_conn_zone $binary_remote_addr zone=gitssh:1m;
      server {
        listen 2222;
        limit_conn gitssh 5;
        # megaware's tailnet IP.
        proxy_pass 100.92.176.64:30022;
        proxy_protocol on;
      }
    '';
  };
}
