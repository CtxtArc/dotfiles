#!/usr/bin/env bash
set -e

NVIM_CONFIG="$HOME/.config/nvim"
NVIM_SHARE="$HOME/.local/share/nvim"
NVIM_STATE="$HOME/.local/state/nvim"
NVIM_CACHE="$HOME/.cache/nvim"
BACKUP_DIR="$HOME/nvim_backup_$(date +%Y%m%d_%H%M%S)"

echo "[+] Initiating final setup with Autopairs and Conform..."

# 1. Backup existing NVChad/LazyVim data
if [ -d "$NVIM_CONFIG" ] || [ -d "$NVIM_SHARE" ] || [ -d "$NVIM_STATE" ] || [ -d "$NVIM_CACHE" ]; then
    echo "[+] Backing up existing Neovim data to $BACKUP_DIR..."
    mkdir -p "$BACKUP_DIR"
    [ -d "$NVIM_CONFIG" ] && mv "$NVIM_CONFIG" "$BACKUP_DIR/config"
    [ -d "$NVIM_SHARE" ] && mv "$NVIM_SHARE" "$BACKUP_DIR/share"
    [ -d "$NVIM_STATE" ] && mv "$NVIM_STATE" "$BACKUP_DIR/state"
    [ -d "$NVIM_CACHE" ] && mv "$NVIM_CACHE" "$BACKUP_DIR/cache"
fi

# 2. Scaffold the clean architecture
echo "[+] Scaffolding new directory structure..."
mkdir -p "$NVIM_CONFIG/lua/custom"
mkdir -p "$NVIM_CONFIG/lua/plugins"

# 3. Core Options & LSP Kill Switch
cat << 'EOF' > "$NVIM_CONFIG/lua/custom/core.lua"
vim.g.mapleader = " "
vim.g.maplocalleader = " "
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.shiftwidth = 4
vim.opt.tabstop = 4
vim.opt.expandtab = true
vim.opt.smartindent = true
vim.opt.clipboard = "unnamedplus"
vim.opt.updatetime = 250
vim.opt.timeoutlen = 300
vim.opt.termguicolors = true
vim.opt.signcolumn = "yes"
vim.opt.splitright = true
vim.opt.splitbelow = true
vim.opt.scrolloff = 8

-- Aggressively kill LSP servers on exit to prevent hang
vim.api.nvim_create_autocmd("VimLeavePre", {
  callback = function()
    local clients = vim.lsp.get_clients()
    for _, client in ipairs(clients) do
      client.stop(true) -- Force stop
    end
  end,
})
EOF

# 4. Keymaps
cat << 'EOF' > "$NVIM_CONFIG/lua/custom/keymaps.lua"
vim.keymap.set('n', '<leader>h', ':nohlsearch<CR>', { desc = "Clear search highlights" })
vim.keymap.set('n', '<leader>e', vim.cmd.Ex, { desc = "Open netrw (file explorer)" })

-- Better window navigation
vim.keymap.set('n', '<C-h>', '<C-w>h', { desc = "Move to left window" })
vim.keymap.set('n', '<C-l>', '<C-w>l', { desc = "Move to right window" })
vim.keymap.set('n', '<C-j>', '<C-w>j', { desc = "Move to lower window" })
vim.keymap.set('n', '<C-k>', '<C-w>k', { desc = "Move to upper window" })

-- Better indenting in visual mode
vim.keymap.set('v', '<', '<gv', { desc = "Indent left" })
vim.keymap.set('v', '>', '>gv', { desc = "Indent right" })
EOF

# 5. Theme
cat << 'EOF' > "$NVIM_CONFIG/lua/plugins/colors.lua"
return {
  {
    "catppuccin/nvim",
    name = "catppuccin",
    priority = 1000,
    config = function()
      require("catppuccin").setup({
        flavour = "mocha",
        integrations = {
          treesitter = true,
          native_lsp = { enabled = true },
          cmp = true,
          bufferline = true,
          telescope = { enabled = true },
          oil = true,
        },
      })
      vim.cmd.colorscheme("catppuccin")
    end,
  }
}
EOF

# 6. LSP (Formatting hooks removed to let conform.nvim handle it)
cat << 'EOF' > "$NVIM_CONFIG/lua/plugins/lsp.lua"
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
      automatic_installation = true,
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
          vim.keymap.set('n', '[d',          vim.diagnostic.goto_prev,  opts)
          vim.keymap.set('n', ']d',          vim.diagnostic.goto_next,  opts)
        end,
      })

      -- C / C++ (0.11 Native)
      vim.lsp.config.clangd = {
        capabilities = capabilities,
        cmd = { "clangd" },
        filetypes = { "c", "cpp", "objc", "objcpp", "cuda", "proto" },
        root_dir = vim.fs.root(0, {
          ".clangd",
          ".clang-tidy",
          ".clang-format",
          "compile_commands.json",
          "compile_flags.txt",
          "configure.ac",
          ".git"
        }),
      }
      vim.lsp.enable("clangd")

      -- RUST (0.11 Native)
      vim.lsp.config.rust_analyzer = {
        capabilities = capabilities,
        cmd = { "rust-analyzer" },
        filetypes = { "rust" },
        root_dir = vim.fs.root(0, { "Cargo.toml", "rust-project.json" }),
        settings = {
          ["rust-analyzer"] = {
            imports = { granularity = { group = "module" }, prefix = "self" },
            cargo = { buildScripts = { enable = true } },
            procMacro = { enable = true },
          },
        },
      }
      vim.lsp.enable("rust_analyzer")
    end,
  },
}
EOF

# 7. Autocomplete (nvim-cmp)
cat << 'EOF' > "$NVIM_CONFIG/lua/plugins/cmp.lua"
return {
  "hrsh7th/nvim-cmp",
  event = "InsertEnter",
  dependencies = {
    "hrsh7th/cmp-nvim-lsp",
    "hrsh7th/cmp-buffer",
    "hrsh7th/cmp-path",
    "L3MON4D3/LuaSnip",
    "saadparwaiz1/cmp_luasnip",
  },
  config = function()
    local cmp = require("cmp")
    local luasnip = require("luasnip")

    cmp.setup({
      snippet = {
        expand = function(args) luasnip.lsp_expand(args.body) end,
      },
      mapping = cmp.mapping.preset.insert({
        ['<C-Space>'] = cmp.mapping.complete(),
        ['<C-e>']     = cmp.mapping.abort(),
        ['<CR>']      = cmp.mapping.confirm({ select = true }),
        ['<Tab>']     = cmp.mapping(function(fallback)
          if cmp.visible() then cmp.select_next_item()
          elseif luasnip.expand_or_jumpable() then luasnip.expand_or_jump()
          else fallback() end
        end, { 'i', 's' }),
        ['<S-Tab>']   = cmp.mapping(function(fallback)
          if cmp.visible() then cmp.select_prev_item()
          elseif luasnip.jumpable(-1) then luasnip.jump(-1)
          else fallback() end
        end, { 'i', 's' }),
      }),
      sources = cmp.config.sources({
        { name = "nvim_lsp" },
        { name = "luasnip" },
        { name = "buffer" },
        { name = "path" },
      }),
    })
  end,
}
EOF

# 8. Telescope (fuzzy finder)
cat << 'EOF' > "$NVIM_CONFIG/lua/plugins/telescope.lua"
return {
  {
    "nvim-telescope/telescope.nvim",
    branch = "master",
    dependencies = {
      "nvim-lua/plenary.nvim",
      { "nvim-telescope/telescope-fzf-native.nvim", build = "make" },
    },
    config = function()
      local telescope = require("telescope")
      local builtin = require("telescope.builtin")

      telescope.setup({
        defaults = {
          path_display = { "smart" },
          file_ignore_patterns = { "node_modules", ".git/", "target/", "dist/" },
        },
      })
      telescope.load_extension("fzf")

      vim.keymap.set('n', '<leader>ff', builtin.find_files,  { desc = "Find files" })
      vim.keymap.set('n', '<leader>fg', builtin.live_grep,   { desc = "Live grep (search text)" })
      vim.keymap.set('n', '<leader>fb', builtin.buffers,     { desc = "Find open buffers" })
      vim.keymap.set('n', '<leader>fr', builtin.oldfiles,    { desc = "Recent files" })
      vim.keymap.set('n', '<leader>fd', builtin.diagnostics, { desc = "Workspace diagnostics" })
      vim.keymap.set('n', '<leader>fs', builtin.lsp_document_symbols, { desc = "Document symbols" })
    end,
  },
}
EOF

# 9. Oil.nvim (file explorer)
cat << 'EOF' > "$NVIM_CONFIG/lua/plugins/oil.lua"
return {
  {
    "stevearc/oil.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
      require("oil").setup({
        default_file_explorer = true,
        view_options = { show_hidden = true },
        keymaps = {
          ["<CR>"]  = "actions.select",
          ["-"]     = "actions.parent",
          ["_"]     = "actions.open_cwd",
          ["g."]    = "actions.toggle_hidden",
          ["q"]     = "actions.close",
          ["<C-p>"] = "actions.preview",
        },
      })
      vim.keymap.set('n', '<leader>e', '<CMD>Oil<CR>', { desc = "Open file explorer" })
      vim.keymap.set('n', '-', '<CMD>Oil<CR>', { desc = "Open parent directory" })
    end,
  },
}
EOF

# 10. Lualine (statusline)
cat << 'EOF' > "$NVIM_CONFIG/lua/plugins/lualine.lua"
return {
  {
    "nvim-lualine/lualine.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons", "catppuccin/nvim" },
    config = function()
      local function lsp_name()
        local clients = vim.lsp.get_clients({ bufnr = 0 })
        if #clients == 0 then return "no lsp" end
        local names = {}
        for _, c in ipairs(clients) do table.insert(names, c.name) end
        return " " .. table.concat(names, ", ")
      end

      require("lualine").setup({
        options = {
          theme = "catppuccin",
          globalstatus = true,
          component_separators = { left = "", right = "" },
          section_separators   = { left = "", right = "" },
        },
        sections = {
          lualine_a = { { "mode", icon = "" } },
          lualine_b = {
            { "branch", icon = "" },
            { "diff",
              symbols = { added = " ", modified = " ", removed = " " },
            },
          },
          lualine_c = {
            { "filename", path = 1, symbols = { modified = "  ", readonly = " 󰌾 " } },
          },
          lualine_x = {
            { "diagnostics",
              symbols = { error = " ", warn = " ", info = " ", hint = "󰝶 " },
            },
            { lsp_name },
            { "filetype", icon_only = false },
          },
          lualine_y = { "progress" },
          lualine_z = { { "location", icon = "" } },
        },
      })
    end,
  },
}
EOF

# 11. Bufferline (tabs at the top)
cat << 'EOF' > "$NVIM_CONFIG/lua/plugins/bufferline.lua"
return {
  {
    "akinsho/bufferline.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    version = "*",
    config = function()
      require("bufferline").setup({
        options = {
          theme = "catppuccin",
          separator_style = "slant",
          show_buffer_close_icons = true,
          show_close_icon = false,
          diagnostics = "nvim_lsp",
          diagnostics_indicator = function(_, _, diag)
            local s = {}
            if diag.error   then table.insert(s, " " .. diag.error)   end
            if diag.warning then table.insert(s, " " .. diag.warning) end
            return table.concat(s, " ")
          end,
          offsets = {
            { filetype = "oil", text = "File Explorer", highlight = "Directory", separator = true },
          },
        },
      })
      -- Navigate buffers
      vim.keymap.set('n', '<Tab>',   '<CMD>BufferLineCycleNext<CR>', { desc = "Next buffer" })
      vim.keymap.set('n', '<S-Tab>', '<CMD>BufferLineCyclePrev<CR>', { desc = "Prev buffer" })
      vim.keymap.set('n', '<leader>x', '<CMD>bdelete<CR>',          { desc = "Close buffer" })
    end,
  },
}
EOF

# 12. Treesitter
cat << 'EOF' > "$NVIM_CONFIG/lua/plugins/treesitter.lua"
return {
  {
    "nvim-treesitter/nvim-treesitter",
    build = ":TSUpdate",
    lazy = false,
    priority = 900,
    config = function()
      local ok, configs = pcall(require, "nvim-treesitter.configs")
      if not ok then
        vim.notify("nvim-treesitter not installed yet. Restart nvim after Lazy finishes.", vim.log.levels.WARN)
        return
      end
      configs.setup({
        ensure_installed = {
          "c", "cpp", "lua", "vim", "vimdoc", "query",
          "rust", "bash", "json", "yaml", "toml",
        },
        sync_install = false,
        auto_install = true,
        highlight = {
          enable = true,
          additional_vim_regex_highlighting = false,
        },
        indent = { enable = true },
      })
    end,
  },
}
EOF

# 13. Autopairs (Auto-close brackets)
cat << 'EOF' > "$NVIM_CONFIG/lua/plugins/autopairs.lua"
return {
  "windwp/nvim-autopairs",
  event = "InsertEnter",
  config = function()
    require("nvim-autopairs").setup({
      check_ts = true,
    })
    -- Wire it up to nvim-cmp
    local cmp_autopairs = require("nvim-autopairs.completion.cmp")
    local cmp = require("cmp")
    cmp.event:on("confirm_done", cmp_autopairs.on_confirm_done())
  end,
}
EOF

# 14.Conform (Pain-free auto-formatting)
cat << 'EOF' > "$NVIM_CONFIG/lua/plugins/conform.lua"
return {
  "stevearc/conform.nvim",
  event = { "BufWritePre" },
  cmd = { "ConformInfo" },
  opts = {
    formatters_by_ft = {
      c = { "clang-format" },
      cpp = { "clang-format" },
      rust = { "rustfmt" },
    },
    format_on_save = {
      timeout_ms = 500,
      lsp_format = "fallback",
    },
  },
}
EOF

# 15. Init.lua (The Entry Point)
cat << 'EOF' > "$NVIM_CONFIG/init.lua"
require("custom.core")
require("custom.keymaps")

-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
  vim.fn.system({
    "git", "clone", "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable",
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup("plugins", {
  change_detection = { notify = false },
})
EOF

echo ""
echo "[+] Setup complete! Autopairs and Conform added."
echo "   Run 'nvim' — Lazy will auto-install everything."
