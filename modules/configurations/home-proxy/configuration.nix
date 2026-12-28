# Oracle Cloud VPS (1 GB RAM): public entry point for services that must not
# depend on megaware (ntfy, Uptime Kuma). Deploy from megaware:
#   nixos-rebuild switch --flake .#home-proxy --target-host root@157.151.28.217
{
  den,
  inputs,
  lib,
  ...
}:
let
  # "haru02w ssh key" (Bitwarden).
  key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFuciYHBgDXdWCjWGcyzt1Wa8AHZdMYqiGzoD1v4Lvuw";
in
{
  den.aspects.home-proxy = {
    includes = [
      den.aspects.base
      den.aspects.openssh
      den.aspects.tailscale
      den.aspects.stable-channel
    ];
    nixos = {
      # Decrypt with the SSH host key (recipient "home-proxy" in .sops.yaml).
      sops = {
        age.keyFile = lib.mkForce null;
        defaultSopsFile = inputs.self + "/secrets/home-proxy.yaml";
      };

      # SSH is open to the internet: keys only.
      services.openssh.settings = {
        PasswordAuthentication = lib.mkForce false;
        KbdInteractiveAuthentication = false;
        PermitRootLogin = lib.mkForce "prohibit-password";
      };
      users.users.haru02w.openssh.authorizedKeys.keys = [ key ];
      # Deploy target for nixos-rebuild --target-host.
      users.users.root.openssh.authorizedKeys.keys = [ key ];
    };
  };
}
