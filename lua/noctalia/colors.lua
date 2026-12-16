-- Modified from tokyonight.nvim (lua/tokyonight/colors/init.lua), Apache-2.0; see NOTICE.
local Util = require("noctalia.util")

local M = {}

--- Palette for a background: transferred from Noctalia's palette file, or
--- tokyonight's own reference palette when there is no usable file yet.
---@param opts noctalia.Config
---@param background "dark"|"light"
---@return noctalia.Palette palette, noctalia.Data? data
function M.palette(opts, background)
  local data = require("noctalia.source").load(opts)
  if data then
    return require("noctalia.transfer").palette(data[background], background, opts.min_contrast), data
  end
  return vim.deepcopy(require("noctalia.reference")[background])
end

---@param opts? noctalia.Config|{background?: "dark"|"light"}
---@return noctalia.ColorScheme, noctalia.Config
function M.setup(opts)
  opts = require("noctalia.config").extend(opts)
  local background = opts.background or (vim.o.background == "light" and "light" or "dark")
  opts.background = background
  -- Upstream group files check `opts.style == "day"` for light-only tweaks.
  opts.style = background == "light" and "day" or "night"

  local palette, data = M.palette(opts, background)

  -- Color Palette
  ---@class noctalia.ColorScheme: noctalia.Palette
  local colors = palette

  Util.bg = colors.bg
  Util.fg = colors.fg

  colors.none = "NONE"

  colors.diff = {
    add = Util.blend_bg(colors.green2, 0.25),
    delete = Util.blend_bg(colors.red1, 0.25),
    change = Util.blend_bg(colors.blue7, 0.15),
    text = colors.blue7,
  }

  colors.git.ignore = colors.dark3
  colors.black = Util.blend_bg(colors.bg, 0.8, "#000000")
  colors.border_highlight = Util.blend_bg(colors.blue1, 0.8)
  colors.border = colors.black

  -- Popups and statusline always get a dark background
  colors.bg_popup = colors.bg_dark
  colors.bg_statusline = colors.bg_dark

  -- Sidebar and Floats are configurable
  colors.bg_sidebar = opts.styles.sidebars == "transparent" and colors.none
    or opts.styles.sidebars == "dark" and colors.bg_dark
    or colors.bg

  colors.bg_float = opts.styles.floats == "transparent" and colors.none
    or opts.styles.floats == "dark" and colors.bg_dark
    or colors.bg

  colors.bg_visual = Util.blend_bg(colors.blue0, 0.4)
  colors.bg_search = colors.blue0
  colors.fg_sidebar = colors.fg_dark
  colors.fg_float = colors.fg

  colors.error = colors.red1
  colors.todo = colors.blue
  colors.warning = colors.yellow
  colors.info = colors.blue2
  colors.hint = colors.teal

  colors.rainbow = {
    colors.blue,
    colors.yellow,
    colors.green,
    colors.teal,
    colors.magenta,
    colors.purple,
    colors.orange,
    colors.red,
  }

  -- :terminal uses Noctalia's own ANSI colors, so it matches the terminal
  -- emulator Noctalia themes. Without a palette file, bright = normal.
  local tokens = data and data[background] or {}
  colors.terminal = {}
  for _, name in ipairs({ "black", "red", "green", "yellow", "blue", "magenta", "cyan", "white" }) do
    local normal = tokens["terminal_normal_" .. name]
      or (name == "black" and colors.black)
      or (name == "white" and colors.fg_dark)
      or colors[name]
    colors.terminal[name] = normal
    colors.terminal[name .. "_bright"] = tokens["terminal_bright_" .. name]
      or (name == "black" and colors.terminal_black)
      or (name == "white" and colors.fg)
      or normal
  end

  opts.on_colors(colors)

  return colors, opts
end

return M
