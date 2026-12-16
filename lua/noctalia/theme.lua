-- Modified from tokyonight.nvim (lua/tokyonight/theme.lua), Apache-2.0; see NOTICE.
local M = {}

---@param opts? noctalia.Config
function M.setup(opts)
  opts = require("noctalia.config").extend(opts)

  local colors, copts = require("noctalia.colors").setup(opts)
  local groups = require("noctalia.groups").setup(colors, copts)

  -- Also unsets g:colors_name, so 'background' changes made while applying
  -- never re-trigger a colorscheme.
  vim.cmd("hi clear")

  vim.o.termguicolors = true
  vim.g.colors_name = "noctalia"

  for group, hl in pairs(groups) do
    hl = type(hl) == "string" and { link = hl } or hl
    vim.api.nvim_set_hl(0, group, hl)
  end

  if copts.terminal_colors then
    M.terminal(colors)
  end

  return colors, groups, copts
end

---@param colors noctalia.ColorScheme
function M.terminal(colors)
  local t = colors.terminal
  for i, name in ipairs({ "black", "red", "green", "yellow", "blue", "magenta", "cyan", "white" }) do
    vim.g["terminal_color_" .. (i - 1)] = t[name]
    vim.g["terminal_color_" .. (i + 7)] = t[name .. "_bright"]
  end
end

return M
