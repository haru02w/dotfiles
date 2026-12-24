{
  inputs,
  den,
  ...
}:
{
  flake-file.inputs.nixos-hardware = {
    url = "github:NixOS/nixos-hardware";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.zephyrus.includes = [
    den.aspects.nvidia
    den.aspects.firmware
    den.aspects.grub
  ];
  den.aspects.zephyrus.nixos = {
    imports = [
      inputs.nixos-hardware.nixosModules.asus-zephyrus-ga401
    ];
    boot.binfmt.emulatedSystems = [ "aarch64-linux" ];
    services.asusd.enable = true;
    systemd.services.asusd = {
      wants = [ "power-profiles-daemon.service" ];
      after = [ "power-profiles-daemon.service" ];
    };
    boot.kernelParams = [
      "pcie_aspm.policy=powersupersave"
    ];
    boot.extraModprobeConfig = ''
      options nvidia NVreg_EnableS0ixPowerManagement=1
    '';
    services.udev.extraRules = ''
      ACTION=="add", SUBSYSTEM=="pci", ATTR{power/control}="auto"
    '';
    services.logind.settings.Login = {
      HandleLidSwitch = "suspend";
      HandleLidSwitchExternalPower = "suspend";
      HandleLidSwitchDocked = "ignore";
    };
  };
}
