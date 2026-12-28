{
  inputs,
  lib,
  den,
  ...
}:
{
  den = {
    # Defaults
    default = {
      nixos.system.stateVersion = "26.05";
      homeManager.home.stateVersion = "26.05";
      includes = [
        den.batteries.define-user
        den.batteries.hostname
        den.batteries.inputs'
        den.batteries.self'
      ];
    };

    # Schemas
    schema.host.includes = [ den.batteries.mutual-provider ];
    schema.user = {
      classes = lib.mkDefault [ "homeManager" ];
      includes = [ den.batteries.mutual-provider ];
    };

    # Hosts
    hosts = {
      x86_64-linux.zephyrus.users.haru02w = { };
      x86_64-linux."zephyrus-wsl".users.haru02w = { };
      x86_64-linux.megaware = {
        instantiate = inputs.nixpkgs-stable.lib.nixosSystem;
        home-manager.module = inputs.home-manager-stable.nixosModules.home-manager;
        users.haru02w = { };
      };
      x86_64-linux."home-proxy" = {
        instantiate = inputs.nixpkgs-stable.lib.nixosSystem;
        home-manager.module = inputs.home-manager-stable.nixosModules.home-manager;
        users.haru02w = { };
      };
    };

    # Standalone home-manager (non-NixOS)
    homes.x86_64-linux = {
      "joaomillane@QIN-120868" = { };
      "haru02w@dev" = { };
    };
  };
}
