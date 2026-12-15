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
