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
