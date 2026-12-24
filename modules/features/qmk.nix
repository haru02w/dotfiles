{
  den.aspects.qmk.nixos =
    { pkgs, ... }:
    {
      hardware.keyboard.qmk.enable = true;
      services.udev.packages = [
        (pkgs.writeTextDir "lib/udev/rules.d/59-vial.rules" ''
          KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{serial}=="*vial:f64c2b3c*", MODE="0600", TAG+="uaccess", TAG+="udev-acl"
        '')
      ];
    };
}
