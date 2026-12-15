return {
  {
    "akinsho/bufferline.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    version = "*",
    config = function()
      require("bufferline").setup({
        options = {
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
