# Standalone home-manager on a non-NixOS host:
# `home-manager switch --flake .#joaomillane@QIN-120868`
{
  den.aspects."joaomillane@QIN-120868".homeManager =
    {
      lib,
      pkgs,
      self',
      ...
    }:
    {
      targets.genericLinux.enable = true;

      nix.package = pkgs.nix;

      home.packages = [ pkgs.glab ];

      programs.rbw.settings.pinentry = self'.packages.pinentry-timeout.override {
        pinentryPackage = pkgs.pinentry-gnome3;
      };

      # Ubuntu GNOME desktop: keep stylix out of it. The kde target overrides
      # XDG_CONFIG_DIRS (drops /etc/xdg) and breaks the GNOME session.
      stylix.targets = {
        fontconfig.enable = false;
        gnome.enable = false;
        gtk.enable = false;
        kde.enable = false;
      };
      # Let the system fontconfig see fonts from the Nix profile.
      fonts.fontconfig.enable = true;

      # Login shell stays bash; hand off to zsh.
      programs.bash = {
        enable = true;
        bashrcExtra = ''
          # The next line updates PATH for the Google Cloud SDK.
          if [ -f "$HOME/.local/share/google-cloud-sdk/path.bash.inc" ]; then source "$HOME/.local/share/google-cloud-sdk/path.bash.inc"; fi

          # The next line enables shell command completion for gcloud.
          if [ -f "$HOME/.local/share/google-cloud-sdk/completion.bash.inc" ]; then source "$HOME/.local/share/google-cloud-sdk/completion.bash.inc"; fi

          export PATH="$HOME/.local/bin:$PATH"
          export NVM_DIR="$HOME/.nvm"
          [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
          [ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion
        '';
        initExtra = ''
          zsh
        '';
      };

      # rqi tab completion; 550 = before compinit
      programs.zsh.initContent = lib.mkOrder 550 ''
        fpath+=(~/Projects/rqi/completions)
      '';
    };
}
