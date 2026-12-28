{
  den.aspects.network = {
    nixos =
      { lib, ... }:
      {
        networking = {
          useDHCP = lib.mkDefault true;
          networkmanager.enable = true;
          # NetworkManager turns it on by default; no host has a mobile modem.
          modemmanager.enable = false;
        };
      };
  };
}
