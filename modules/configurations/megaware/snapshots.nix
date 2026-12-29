# Tiered ZFS snapshots: dense recent history, sparse old milestones. Same pool, so
# this undoes mistakes; it is no backup.
{
  den.aspects.megaware.nixos.services.sanoid = {
    enable = true;
    templates = {
      data = {
        hourly = 24;
        daily = 14;
        weekly = 8;
        monthly = 12;
        yearly = 3;
        # Weeklies on Sunday (sanoid default: Monday).
        weekly_wday = 0;
        autosnap = true;
        autoprune = true;
      };
      system = {
        # Unset keys fall back to sanoid's defaults (hourly = 48).
        hourly = 0;
        daily = 7;
        weekly = 4;
        monthly = 3;
        weekly_wday = 0;
        autosnap = true;
        autoprune = true;
      };
    };
    datasets = {
      "DATA/services" = {
        use_template = [ "data" ];
        recursive = true;
      };
      # Time series rewrite their files constantly: snapshots would only grow.
      "DATA/services/victoriametrics".autosnap = false;
      "DATA/services/victorialogs".autosnap = false;
      # Downloaded ML models (immich.nix): re-downloadable, large.
      "DATA/services/immich-ml-cache".autosnap = false;
      # Container images and the CI cache (forgejo-actions.nix): re-downloadable.
      "DATA/services/containers".autosnap = false;
      "DATA/services/forgejo-runner".autosnap = false;
      "DATA/users" = {
        use_template = [ "data" ];
        recursive = true;
      };
      # DATA/incus is left out: Incus manages its own snapshots. rpool/nix is rebuildable.
      "rpool/root".use_template = [ "system" ];
      "rpool/home".use_template = [ "system" ];
      "rpool/var".use_template = [ "system" ];
    };
  };
}
