{
  perSystem =
    { pkgs, ... }:
    {
      nixvim.module = {
        lsp.servers = {
          asm_lsp.enable = true;
          clangd.enable = true;
          basedpyright = {
            enable = true;
            config.settings.basedpyright.analysis.typeCheckingMode = "basic";
          };
          gopls = {
            enable = true;
            packageFallback = true;
          };
          superhtml.enable = true;
          cssls.enable = true;
          ts_ls.enable = true;
          marksman.enable = true;
          dartls = {
            enable = true;
            packageFallback = true;
          };
          jdtls.enable = true;
          nixd.enable = true;
          bashls.enable = true;
          lua_ls.enable = true;
          jsonls.enable = true;
          yamlls.enable = true;
          taplo.enable = true;
          sqls.enable = true;
          dockerls.enable = true;
          tofu_ls = {
            enable = true;
            config.filetypes = [
              "terraform"
              "terraform-vars"
            ];
          };
        };

        dependencies = {
          go = {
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

        filetype.extension.tf = "terraform";

        plugins = {
          rustaceanvim.enable = true;

          conform-nvim = {
            enable = true;
            autoInstall = {
              enable = true;
              # gofmt comes from dependencies.go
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
              json = [ "prettier" ];
              toml = [ "taplo" ];
              sql = [ "sqlfluff" ];
              terraform = [ "tofu_fmt" ];
              terraform-vars = [ "tofu_fmt" ];
            };
          };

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

          dap-python.enable = true;
          dap-go.enable = true;
          dap-lldb.enable = true;
        };

        extraPackages = [ pkgs.vscode-extensions.vadimcn.vscode-lldb.adapter ];

        extraPackagesAfter = with pkgs; [
          rustc
          cargo
          jdk
        ];
      };
    };
}
