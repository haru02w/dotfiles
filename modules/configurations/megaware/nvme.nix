# Puskill NVMe (the BIOS cannot boot it; no redundancy, so no data on it):
#   part1 megaware-swap  32G  swap, below zram, catches memory spikes
#   part2 megaware-l2arc rest DATA read cache (L2ARC); losing it loses nothing.
# The cache vdev is pool state, added once with:
#   zpool add DATA cache /dev/disk/by-id/nvme-PUSKILL_SSD_128GB_AA000000000000000008-part2
{
  den.aspects.megaware.nixos = {
    swapDevices = [
      {
        device = "/dev/disk/by-partlabel/megaware-swap";
        # Lower than zramSwap (5): compressed RAM first, NVMe only for overflow.
        priority = 1;
      }
    ];
  };
}
