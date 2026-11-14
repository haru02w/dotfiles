{
  perSystem =
    { pkgs, ... }:
    {
      nixvim.module = {
        lsp.servers = {
          asm_lsp.enable = true; # assembly
          clangd.enable = true; # clang
          # python; a project's pyrightconfig.json still wins over this
          basedpyright = {
            enable = true;
            config.settings.basedpyright.analysis.typeCheckingMode = "basic";
          };
          # go; a project devshell's gopls (matching its go toolchain) wins over this
          gopls = {
            enable = true;
            packageFallback = true;
          };
          superhtml.enable = true; # html
          cssls.enable = true; # css
          ts_ls.enable = true; # typescript
          marksman.enable = true; # markdown
          # dart (flutter-tools disabled); the server package is dart itself, so fall back
          dartls = {
            enable = true;
            packageFallback = true;
          };
          jdtls.enable = true; # java
          nixd.enable = true; # nix
          bashls.enable = true; # bash
          lua_ls.enable = true; # lua
          jsonls.enable = true; # json
          yamlls.enable = true; # yaml
          taplo.enable = true; # toml
          sqls.enable = true; # sql
          dockerls.enable = true; # docker
          # opentofu
          tofu_ls = {
            enable = true;
            config.filetypes = [
              "opentofu"
              "opentofu-vars"
              "terraform"
              "terraform-vars"
            ];
          };
        };

        # toolchains as fallbacks, so a project devshell's versions win over these
        dependencies = {
          go = {
            # also provides gofmt
            enable = true;
            packageFallback = true;
          };
          gcc = {
            enable = true;
            packageFallback = true;
          };
          python3 = {
            enable = true;
            packageFallback = true;
          };
          nodejs = {
            enable = true;
            packageFallback = true;
          };
          rust-analyzer = {
            enable = true;
            packageFallback = true;
          };
        };

        # empty .tf files default to "tf"
        filetype.extension.tf = "terraform";

        plugins = {
          # rust (rust-analyzer + codelldb dap)
          rustaceanvim.enable = true;

          # enableFormat
          conform-nvim = {
            enable = true;
            autoInstall = {
              enable = true;
              # gofmt ships with go, already provided as a fallback by dependencies.go
              overrides.gofmt = null;
            };
            settings.formatters_by_ft = {
              python = [ "black" ];
              go = [ "gofmt" ];
              rust = [ "rustfmt" ];
              css = [ "prettier" ];
              javascript = [ "prettier" ];
              javascriptreact = [ "prettier" ];
              typescript = [ "prettier" ];
              typescriptreact = [ "prettier" ];
              markdown = [ "deno_fmt" ];
              nix = [ "nixfmt" ];
              sh = [ "shfmt" ];
              bash = [ "shfmt" ];
              lua = [ "stylua" ];
              json = [ "jsonfmt" ];
              toml = [ "taplo" ];
              sql = [ "sqlfluff" ];
              terraform = [ "tofu_fmt" ];
              terraform-vars = [ "tofu_fmt" ];
              opentofu = [ "tofu_fmt" ];
              opentofu-vars = [ "tofu_fmt" ];
            };
          };

          # enableExtraDiagnostics
          lint = {
            enable = true;
            autoInstall.enable = true;
            lintersByFt = {
              sh = [ "shellcheck" ];
              bash = [ "shellcheck" ];
              nix = [
                "statix"
                "deadnix"
              ];
              markdown = [ "markdownlint-cli2" ];
              lua = [ "luacheck" ];
              sql = [ "sqlfluff" ];
              dockerfile = [ "hadolint" ];
            };
          };

          # enableDAP
          dap-python.enable = true;
          dap-go.enable = true;
          dap-lldb.enable = true;
        };

        # toolchains with no nixvim dependency option, also as fallbacks
        extraPackagesAfter = with pkgs; [
          rustc
          cargo
          jdk
        ];
      };
    };
}
