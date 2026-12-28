{ den, ... }:
{
  den.aspects.headless = {
    includes = [
      den.aspects.agents
      den.aspects.base
      den.aspects.git
      den.aspects.zsh
      den.aspects.starship
      den.aspects.direnv
      den.aspects.docker
      den.aspects.openssh
      den.aspects.nix-ld
      den.aspects.stylix
      den.aspects.nixvim
      den.aspects.tmux
      den.aspects.rbw
      den.aspects.tailscale
    ];

    nixos = _: { };
    homeManager =
      { pkgs, ... }:
      {
        home.packages = with pkgs; [
          btop
          libqalculate
          tldr
          zip
          unzip
          p7zip
        ];
      };
  };
}
