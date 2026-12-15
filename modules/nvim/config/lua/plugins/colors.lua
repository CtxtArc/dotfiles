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
