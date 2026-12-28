# Oracle Cloud VM.Standard.E2.1.Micro (x86_64, UEFI, virtio-scsi boot volume),
# installed with nixos-infect over the Ubuntu 26.04 Minimal image.
{
  den.aspects.home-proxy.nixos =
    { modulesPath, ... }:
    {
      imports = [ (modulesPath + "/profiles/qemu-guest.nix") ];

      boot.loader = {
        efi.efiSysMountPoint = "/boot/efi";
        # The 106 MB ESP only holds GRUB; kernels live on the 1 GB /boot partition.
        grub = {
          efiSupport = true;
          efiInstallAsRemovable = true;
          device = "nodev";
        };
      };
      # Boot output in the OCI serial console history.
      boot.kernelParams = [ "console=ttyS0" ];
      boot.initrd.availableKernelModules = [
        "ata_piix"
        "uhci_hcd"
        "xen_blkfront"
        "vmw_pvscsi"
      ];
      boot.initrd.kernelModules = [ "nvme" ];

      fileSystems = {
        "/" = {
          device = "/dev/disk/by-uuid/f7b1b578-d8ee-46b9-bbbf-efb5fc889a09";
          fsType = "ext4";
        };
        "/boot" = {
          device = "/dev/disk/by-uuid/63e390c4-1aa9-4f22-86e9-dba6cf20307f";
          fsType = "ext4";
        };
        "/boot/efi" = {
          device = "/dev/disk/by-uuid/6F9B-0E15";
          fsType = "vfat";
        };
      };

      # 1 GB RAM.
      zramSwap.enable = true;
    };
}
