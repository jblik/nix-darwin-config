{
  pkgs,
  lib,
  user,
  ...
}:
{
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    withRuby = false;
    withPython3 = false;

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
      which-key-nvim
      fzf-lua
      trouble-nvim
      neo-tree-nvim
      aerial-nvim
      (pkgs.vimUtils.buildVimPlugin {
        pname = "nvim-sops";
        version = "0-unstable-2026-11-17";
        src = pkgs.fetchFromGitHub {
          owner = "dawidd6";
          repo = "nvim-sops";
          rev = "d9366b41426c966458bc8ba08a314a9573ee2d29";
          hash = "sha256-taR28OYtidOzq3ymX3sVI6GrUCyn33R5oOrzwy1fjkQ=";
        };
      })
      (pkgs.vimUtils.buildVimPlugin {
        pname = "jjannotate.nvim";
        version = "0-unstable-2026-09-22";
        # repo uses sha256 git objects, which fetchgit cannot clone
        src = pkgs.fetchzip {
          url = "https://tangled.org/ronshavit.com/jjannotate.nvim/archive/77803a031f479c073464f1ec7d846f397aefd523a3cddb4c0be0bdb2c4f5d2b3.tar.gz";
          hash = "sha256-AF60dSzN6J+dxEUqhRZ4xUGmT8f3dVzwraNErtnHk+E=";
        };
      })
    ];

    extraPackages =
      with pkgs;
      [
        bash-language-server
        dockerfile-language-server
        fzf
        nixd
        nixfmt
        pyright
        ripgrep
        vscode-langservers-extracted
      ]
      ++ lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
        fantomas
        fsautocomplete
        helm-ls
        roslyn-ls
        terraform-ls
        typescript-language-server
      ];

    initLua = ''
      vim.g.mapleader = " "
      vim.g.maplocalleader = " "
      vim.opt.termguicolors = true
      vim.opt.number = true

      local function transparent_background()
        for _, group in ipairs({
          "Normal",
          "NormalNC",
          "NormalFloat",
          "FloatBorder",
          "SignColumn",
          "EndOfBuffer",
          "NeoTreeNormal",
          "NeoTreeNormalNC",
        }) do
          vim.cmd("highlight " .. group .. " guibg=NONE ctermbg=NONE")
        end
        vim.api.nvim_set_hl(0, "StatusLine", {
          fg = "#181926",
          bg = "#a6da95",
          bold = true,
        })
        vim.api.nvim_set_hl(0, "StatusLineNC", {
          fg = "#808793",
          bg = "#24273a",
        })
      end

      vim.api.nvim_create_autocmd("ColorScheme", {
        callback = transparent_background,
      })
      transparent_background()

      vim.filetype.add({
        extension = { gotmpl = "gotmpl" },
        pattern = {
          [".*/templates/.*%.ya?ml"] = "helm",
          [".*/templates/.*%.tpl"] = "helm",
        },
      })

      vim.api.nvim_create_autocmd("FileType", {
        pattern = "fsharp",
        callback = function(args)
          vim.bo[args.buf].commentstring = "// %s"
        end,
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
      vim.lsp.config("nixd", {
        settings = {
          nixd = {
            nixpkgs = {
              expr = 'import ${pkgs.path} { system = "${pkgs.stdenv.hostPlatform.system}"; config.allowUnfree = true; }',
            },
            formatting = { command = { "nixfmt" } },
          },
        },
        before_init = function(_, config)
          local root = config.root_dir and vim.uv.fs_realpath(config.root_dir)
          if not root then return end
          local flake = '(builtins.getFlake ' .. vim.json.encode(root) .. ')'
          local settings = config.settings.nixd
          local darwin_root = vim.uv.fs_realpath("/etc/nix-darwin")
          if darwin_root and root == darwin_root then
            local darwin = flake .. '.darwinConfigurations."Jacobs-MacBook-Pro"'
            settings.nixpkgs.expr = darwin .. '.pkgs'
            settings.options = {
              darwin = { expr = darwin .. '.options' },
              home_manager = {
                expr = darwin .. '.options.home-manager.users.type.getSubOptions []',
              },
            }
          ${lib.optionalString (user.profile == "personal") ''
            elseif root == "${user.homeDirectory}/projects/nixos-server" then
              local server = flake .. '.nixosConfigurations."nixos-server"'
              settings.nixpkgs.expr = server .. '.pkgs'
              settings.options = { nixos = { expr = server .. '.options' } }
          ''}
          end
        end,
      })
      vim.lsp.enable({
        "bashls",
        "dockerls",
        "jsonls",
        "nixd",
        "pyright",
        ${lib.optionalString pkgs.stdenv.hostPlatform.isDarwin ''
          "fsautocomplete",
          "helm_ls",
          "roslyn_ls",
          "terraformls",
          "ts_ls",
        ''}
      })

      require("fzf-lua").setup({})
      require("trouble").setup({})
      require("neo-tree").setup({
        filesystem = {
          filtered_items = { hide_dotfiles = false },
          cwd_target = { sidebar = "global", current = "global" },
        },
      })
      require("aerial").setup({})
      require("sops").setup()

      local wk = require("which-key")
      wk.setup({ preset = "modern" })
      wk.add({
        { "<leader>?", function() wk.show({ global = false }) end, desc = "Buffer keymaps" },

        { "<leader>c", group = "code" },
        { "<leader>cf", function() vim.lsp.buf.format() end, desc = "Format file" },
        { "<leader>ca", function() vim.lsp.buf.code_action() end, desc = "Code action" },
        { "<leader>cr", function() vim.lsp.buf.rename() end, desc = "Rename symbol" },
        { "<leader>cd", function() vim.diagnostic.open_float() end, desc = "Show diagnostic" },
        { "<leader>ch", function()
          local filter = { bufnr = 0 }
          vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled(filter), filter)
        end, desc = "Toggle type hints" },

        { "<leader>f", group = "find" },
        { "<leader>ff", "<cmd>FzfLua files<cr>", desc = "Files" },
        { "<leader>fg", "<cmd>FzfLua live_grep<cr>", desc = "Grep (search everywhere)" },
        { "<leader>fw", "<cmd>FzfLua grep_cword<cr>", desc = "Word under cursor" },
        { "<leader>fb", "<cmd>FzfLua buffers<cr>", desc = "Buffers" },
        { "<leader>fr", "<cmd>FzfLua oldfiles<cr>", desc = "Recent files" },
        { "<leader>fs", "<cmd>FzfLua lsp_document_symbols<cr>", desc = "Symbols in file" },
        { "<leader>fS", "<cmd>FzfLua lsp_live_workspace_symbols<cr>", desc = "Symbols in workspace" },
        { "<leader>fc", "<cmd>FzfLua commands<cr>", desc = "Commands" },
        { "<leader>fk", "<cmd>FzfLua keymaps<cr>", desc = "Keymaps" },
        { "<leader>fh", "<cmd>FzfLua helptags<cr>", desc = "Help" },
        { "<leader>f.", "<cmd>FzfLua resume<cr>", desc = "Resume last search" },

        { "<leader>e", "<cmd>Neotree toggle reveal<cr>", desc = "File tree" },
        { "<leader>a", "<cmd>AerialToggle<cr>", desc = "Structure (outline)" },
        { "<leader>g", function() require("jjannotate").toggle() end, desc = "Annotate (jj blame)" },

        { "<leader>x", group = "trouble" },
        { "<leader>xx", "<cmd>Trouble diagnostics toggle<cr>", desc = "Diagnostics (project)" },
        { "<leader>xX", "<cmd>Trouble diagnostics toggle filter.buf=0<cr>", desc = "Diagnostics (buffer)" },
        { "<leader>xs", "<cmd>Trouble symbols toggle focus=false<cr>", desc = "Symbols" },
        { "<leader>xl", "<cmd>Trouble lsp toggle focus=false win.position=right<cr>", desc = "LSP definitions / references" },
        { "<leader>xq", "<cmd>Trouble qflist toggle<cr>", desc = "Quickfix list" },
      })
    '';
  };
}
