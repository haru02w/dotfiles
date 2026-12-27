{ den, ... }:
{
  den.aspects.megaware.includes = [
    den.aspects.kvm-intel
    den.aspects.firmware
  ];
  den.aspects.megaware.nixos =
    { modulesPath, ... }:
    {
      imports = [
        (modulesPath + "/installer/scan/not-detected.nix")
      ];

      # rpool disks sit on SATA->USB adapters (ehci + usb_storage/uas); DATA
      # HDDs are on AHCI. The rpool import waits (up to 60s) for all mirror
      # members to show up before falling back to a degraded import.
      boot.initrd.availableKernelModules = [
        "ahci"
        "ehci_pci"
        "xhci_pci"
        "usb_storage"
        "uas"
        "sd_mod"
        "nvme"
      ];
    };
}
