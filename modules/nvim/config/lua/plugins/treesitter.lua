return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "master", -- the new "main" branch has a different API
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
