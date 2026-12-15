return {
  {
    "williamboman/mason.nvim",
    build = ":MasonUpdate",
    opts = {},
  },
  {
    "williamboman/mason-lspconfig.nvim",
    dependencies = { "williamboman/mason.nvim" },
    opts = {
      ensure_installed = { "rust_analyzer", "clangd" },
    },
  },
  {
    "neovim/nvim-lspconfig",
    dependencies = {
      "williamboman/mason.nvim",
      "williamboman/mason-lspconfig.nvim",
      "hrsh7th/cmp-nvim-lsp",
    },
    config = function()
      local capabilities = require("cmp_nvim_lsp").default_capabilities()

      -- Global LSP Keymaps
      vim.api.nvim_create_autocmd('LspAttach', {
        callback = function(event)
          local opts = { buffer = event.buf }
          vim.keymap.set('n', 'K',           vim.lsp.buf.hover,        opts)
          vim.keymap.set('n', 'gd',          vim.lsp.buf.definition,   opts)
          vim.keymap.set('n', 'gr',          vim.lsp.buf.references,   opts)
          vim.keymap.set('n', 'gi',          vim.lsp.buf.implementation, opts)
          vim.keymap.set('n', '<leader>ca',  vim.lsp.buf.code_action,  opts)
          vim.keymap.set('n', '<leader>rn',  vim.lsp.buf.rename,       opts)
          vim.keymap.set('n', '<leader>d',   vim.diagnostic.open_float, opts)
          vim.keymap.set('n', '[d', function() vim.diagnostic.jump({ count = -1, float = true }) end, opts)
          vim.keymap.set('n', ']d', function() vim.diagnostic.jump({ count = 1, float = true }) end, opts)
        end,
      })

      -- Applies to every server
      vim.lsp.config("*", { capabilities = capabilities })

      -- C / C++ (0.11 native API; root_markers is resolved per buffer)
      vim.lsp.config("clangd", {
        cmd = { "clangd" },
        filetypes = { "c", "cpp", "objc", "objcpp", "cuda", "proto" },
        root_markers = {
          ".clangd",
          ".clang-tidy",
          ".clang-format",
          "compile_commands.json",
          "compile_flags.txt",
          "configure.ac",
          ".git",
        },
      })
      vim.lsp.enable("clangd")

      -- Rust
      vim.lsp.config("rust_analyzer", {
        cmd = { "rust-analyzer" },
        filetypes = { "rust" },
        root_markers = { "Cargo.toml", "rust-project.json" },
        settings = {
          ["rust-analyzer"] = {
            imports = { granularity = { group = "module" }, prefix = "self" },
            cargo = { buildScripts = { enable = true } },
            procMacro = { enable = true },
          },
        },
      })
      vim.lsp.enable("rust_analyzer")
    end,
  },
}
