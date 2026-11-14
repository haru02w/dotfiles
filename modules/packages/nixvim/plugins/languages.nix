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
          dartls.enable = true; # dart (flutter-tools disabled)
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

        # empty .tf files default to "tf"
        filetype.extension.tf = "terraform";

        plugins = {
          # rust (rust-analyzer + codelldb dap)
          rustaceanvim.enable = true;

          # enableFormat
          conform-nvim = {
            enable = true;
            autoInstall.enable = true;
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

        extraPackages = with pkgs; [
          # toolchains not auto-pulled by the lsp/formatter/linter modules
          go
          gcc
          python3
          rustc
          cargo
          rust-analyzer
          nodejs
          jdk
          dart
        ];
      };
    };
}
