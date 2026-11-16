{
  pkgs,
  pkgs-unstable,
  ...
}:
{
  programs.neovim = {
    enable = true;

    plugins = with pkgs.vimPlugins; [
      (nvim-treesitter.withPlugins (p: [
        p.bash
        p.c_sharp
        p.dockerfile
        p.fsharp
        p.gotmpl
        p.hcl
        p.helm
        p.javascript
        p.json
        p.nix
        p.python
        p.terraform
        p.tsx
        p.typescript
      ]))
      nvim-lspconfig
      blink-cmp
    ];

    extraPackages =
      with pkgs;
      [
        bash-language-server
        dockerfile-language-server
        helm-ls
        nixd
        pyright
        terraform-ls
        typescript-language-server
        vscode-langservers-extracted
      ]
      # 26.05 has no darwin cache hit for these, building them bootstraps dotnet from source
      ++ (with pkgs-unstable; [
        fsautocomplete
        roslyn-ls
      ]);

    initLua = ''
      vim.filetype.add({
        extension = { gotmpl = "gotmpl" },
        pattern = {
          [".*/templates/.*%.ya?ml"] = "helm",
          [".*/templates/.*%.tpl"] = "helm",
        },
      })

      vim.api.nvim_create_autocmd("FileType", {
        callback = function(args)
          pcall(vim.treesitter.start, args.buf)
        end,
      })

      require("blink.cmp").setup({
        keymap = { preset = "default" },
        sources = { default = { "lsp", "path", "buffer" } },
        signature = { enabled = true },
      })

      vim.lsp.config("*", { capabilities = require("blink.cmp").get_lsp_capabilities() })
      vim.lsp.enable({
        "bashls",
        "dockerls",
        "fsautocomplete",
        "helm_ls",
        "jsonls",
        "nixd",
        "pyright",
        "roslyn_ls",
        "terraformls",
        "ts_ls",
      })
    '';
  };
}
