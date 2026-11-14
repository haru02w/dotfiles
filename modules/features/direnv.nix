{
  den.aspects.direnv.homeManager =
    { pkgs, ... }:
    {
      programs.direnv.enable = true;
      programs.direnv.nix-direnv.enable = true;
      home.sessionVariables.DIRENV_LOG_FORMAT = "";

      home.packages = [ pkgs.devenv ];
    };
}
