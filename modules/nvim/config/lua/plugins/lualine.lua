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
          theme = "catppuccin-mocha",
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
