{
  den.aspects.direnv.homeManager =
    { pkgs, ... }:
    {
      programs.direnv.enable = true;
      programs.direnv.nix-direnv.enable = true;
      programs.direnv.config.global.log_format = "-";

      home.packages = [ pkgs.devenv ];
    };
}
