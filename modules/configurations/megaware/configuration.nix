{ den, lib, ... }:
{
  den.aspects.megaware = {
    includes = [
      den.aspects.headless
    ];
    nixos = _: {
      # /home/haru02w is on the DATA pool, which is imported after activation;
      # keep the age key on rpool so sops-nix can decrypt the user password.
      sops.age.keyFile = lib.mkForce "/var/lib/sops-nix/key.txt";

      # "haru02w ssh key" (Bitwarden) — also the sops age recipient.
      # Keeps SSH access working even if sops can't decrypt the password.
      users.users.haru02w.openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFuciYHBgDXdWCjWGcyzt1Wa8AHZdMYqiGzoD1v4Lvuw"
      ];
    };
  };
}
