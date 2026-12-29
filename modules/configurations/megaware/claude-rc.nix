# Claude Code Remote Control server, started at boot (linger). Not in $HOME: Claude
# never saves trust for the home directory, so a headless `claude rc` cannot start there.
# ~/workspace needs a one-time `claude` run by hand to accept its trust dialog.
{
  den.aspects.megaware.nixos =
    { lib, ... }:
    {
      users.users.haru02w.linger = true;
      systemd.tmpfiles.rules = [ "d /home/haru02w/workspace 0755 haru02w users -" ];

      systemd.user.services.claude-rc = {
        wantedBy = [ "default.target" ];
        unitConfig.ConditionUser = "haru02w";
        # The user manager's PATH is minimal: give sessions the user's and the system's tools.
        environment.PATH = lib.mkForce "%h/.nix-profile/bin:/etc/profiles/per-user/%u/bin:/run/wrappers/bin:/run/current-system/sw/bin";
        serviceConfig = {
          WorkingDirectory = "%h/workspace";
          ExecStart = "%h/.nix-profile/bin/claude --dangerously-skip-permissions rc";
          Restart = "always";
          RestartSec = 30;
        };
      };
    };
}
