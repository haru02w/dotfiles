{
  perSystem =
    { pkgs, ... }:
    {
      nixvim.module = {
        plugins = {
          blink-cmp = {
            enable = true;
            settings = {
              keymap.preset = "enter";
              completion = {
                list.selection.preselect = false;
                trigger.show_on_trigger_character = false;
              };
              signature = {
                enabled = true;
                trigger.show_on_accept = true;
                window.show_documentation = true;
              };
              sources = {
                default = [
                  "snippets"
                  "lsp"
                  "path"
                  "buffer"
                  "ripgrep"
                  "emoji"
                  "avante"
                  "dictionary"
                ];
                providers = {
                  snippets.score_offset = 6;
                  lsp.score_offset = 5;
                  path.score_offset = 4;
                  emoji = {
                    module = "blink-emoji";
                    name = "Emoji";
                    score_offset = 3;
                  };
                  ripgrep = {
                    module = "blink-ripgrep";
                    name = "Ripgrep";
                    async = true;
                    score_offset = 2;
                  };
                  dictionary = {
                    module = "blink-cmp-dictionary";
                    name = "Dict";
                    async = true;
                    score_offset = -100;
                    opts.dictionary_files = [ "${pkgs.scowl}/share/dict/wamerican.50" ];
                  };
                  avante = {
                    module = "blink-cmp-avante";
                    name = "Avante";
                    score_offset = 100;
                  };
                };
              };
            };
          };

          blink-emoji.enable = true;
          blink-ripgrep.enable = true;
          blink-cmp-dictionary.enable = true;
          blink-cmp-avante.enable = true;

          friendly-snippets.enable = true;
        };

        dependencies.ripgrep.enable = true;

        extraPackages = with pkgs; [ wordnet ];
      };
    };
}
