{
  den,
  inputs,
  lib,
  ...
}:
{
  den.aspects.megaware = {
    includes = [
      den.aspects.headless
      den.aspects.stable-channel
    ];
    nixos = _: {
      # Decrypt with the SSH host key (recipient "megaware" in .sops.yaml), not a personal age key.
      sops = {
        age.keyFile = lib.mkForce null;
        defaultSopsFile = inputs.self + "/secrets/megaware.yaml";
      };

      # "haru02w ssh key" (Bitwarden) — also the sops age recipient.
      # Keeps SSH access working even if sops can't decrypt the password.
      users.users.haru02w.openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFuciYHBgDXdWCjWGcyzt1Wa8AHZdMYqiGzoD1v4Lvuw"
      ];
    };
  };
}
