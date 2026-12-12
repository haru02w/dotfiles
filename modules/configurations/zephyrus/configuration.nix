{ den, ... }:
{
  den.aspects.zephyrus = {
    includes = [
      (den.batteries.vm-autologin "haru02w")
      den.aspects.desktop
      den.aspects.kanata
    ];
    nixos = {
      # Extra swap for local LLM inference (Magnitude counts free swap in its memory budget).
      swapDevices = [
        {
          device = "/var/lib/swapfile";
          size = 8 * 1024;
        }
      ];
    };
    provides.to-users.homeManager = _: { };
  };
}
