# Standalone home-manager on a non-NixOS host (Debian LXC):
# `home-manager switch --flake .#haru02w@dev`
{ den, ... }:
{
  den.aspects."haru02w@dev" = {
    includes = [ den.aspects.headless ];

    homeManager =
      { pkgs, ... }:
      {
        targets.genericLinux.enable = true;

        nix.package = pkgs.nix;

        # Headless LXC: no dconf D-Bus service, so activation would fail.
        dconf.enable = false;

        # ai-memory, codegraph, etc. are installed outside nix.
        home.sessionPath = [ "$HOME/.local/bin" ];
      };
  };
}
