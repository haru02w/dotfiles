{ lib, ... }:
{
  den.aspects.kanata.nixos.services.kanata = {
    enable = true;
    keyboards.internal.config = lib.mkDefault ''
      (defsrc caps)
      (deflayer base lctl)
    '';
  };
}
