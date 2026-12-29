{ inputs, lib, ... }:
let
  # 2-way mirror. sys0 (Fujitsu K95BT9826HSW, /boot) was detached on 2026-12-28
  # after USB dropouts; sys1/sys2 keep their names so their partition labels match.
  # All SATA ports are taken by the DATA HDDs, so these sit on SATA->USB adapters; the BIOS (ASUS P8H61, no NVMe boot) can boot any of
  # them. Referenced by ata- id (the USB ids repeat across cheap adapters) so
  # they stay stable if moved to SATA.
  disks = {
    sys1 = {
      device = "/dev/disk/by-id/ata-FUJITSU_MJA2160BH_G2_K95BT9926SR8";
      boot = "/boot-1";
    };
    sys2 = {
      device = "/dev/disk/by-id/ata-KINGSTON_SA400S37120G_50026B73800BE65D";
      boot = "/boot-2";
    };
  };

  mkDisk = _: d: {
    inherit (d) device;
    type = "disk";
    content = {
      type = "gpt";
      partitions = {
        bios = {
          size = "1M";
          type = "EF02";
        };
        # vfat + EF00 so switching to UEFI later is just a bootloader change.
        boot = {
          size = "1G";
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = d.boot;
            mountOptions = [
              "umask=0077"
              "nofail"
            ];
          };
        };
        zfs = {
          size = "100%";
          content = {
            type = "zfs";
            pool = "rpool";
          };
        };
      };
    };
  };
in
{
  flake-file.inputs.disko = {
    url = "github:nix-community/disko";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  den.aspects.megaware.nixos = {
    imports = [ inputs.disko.nixosModules.disko ];

    disko.devices = {
      disk = lib.mapAttrs mkDisk disks;

      zpool.rpool = {
        type = "zpool";
        mode = "mirror";
        options = {
          ashift = "12";
          autotrim = "on";
        };
        rootFsOptions = {
          compression = "zstd";
          acltype = "posixacl";
          xattr = "sa";
          dnodesize = "auto";
          normalization = "formD";
          relatime = "on";
          mountpoint = "none";
          canmount = "off";
          "com.sun:auto-snapshot" = "false";
        };
        datasets = {
          root = {
            type = "zfs_fs";
            mountpoint = "/";
            options.mountpoint = "legacy";
          };
          nix = {
            type = "zfs_fs";
            mountpoint = "/nix";
            options = {
              mountpoint = "legacy";
              atime = "off";
            };
          };
          var = {
            type = "zfs_fs";
            mountpoint = "/var";
            options.mountpoint = "legacy";
          };
          home = {
            type = "zfs_fs";
            mountpoint = "/home";
            options.mountpoint = "legacy";
          };
          # Headroom so a full pool can still be recovered (zfs set refreservation=none).
          reserved = {
            type = "zfs_fs";
            options = {
              mountpoint = "none";
              canmount = "off";
              refreservation = "8G";
            };
          };
        };
      };
    };

    # GRUB (BIOS) on every mirror disk, each with its own /boot copy.
    # disko would add both disks to grub.devices with a single /boot; replace
    # that with per-disk mirrors.
    boot.loader.grub = {
      enable = true;
      devices = lib.mkForce [ ];
      mirroredBoots = lib.mapAttrsToList (_: d: {
        devices = [ d.device ];
        path = d.boot;
      }) disks;
    };
  };
}
