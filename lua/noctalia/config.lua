-- Modified from tokyonight.nvim (lua/tokyonight/config.lua), Apache-2.0; see NOTICE.
local M = {}

M.version = "0.1.0"

---@class noctalia.Config
---@field on_colors fun(colors: noctalia.ColorScheme)
---@field on_highlights fun(highlights: noctalia.Highlights, colors: noctalia.ColorScheme)
---@field background? "dark"|"light" Set per load: the background being rendered
---@field style? "night"|"day" Set per load, for upstream groups that check `opts.style == "day"`
M.defaults = {
  -- Palette file Noctalia renders from templates/palette.lua.
  -- Defaults to `stdpath("state")/noctalia/palette.lua`.
  ---@type string?
  palette_path = nil,
  -- Follow Noctalia's dark/light mode by setting 'background' whenever it
  -- changes. `:set background=...` still works until Noctalia's next switch.
  follow_mode = true,
  -- Reload on SIGUSR1, which the `:Noctalia install` template hook sends after
  -- Noctalia rewrites the palette. The community template sends no signal.
  live_reload = true,
  -- Minimum WCAG contrast for text: syntax colors against the editor and popup
  -- backgrounds, and any highlight's text against its own background (inline
  -- code, tabs, ...). Colors below it are darkened or lightened until they
  -- reach it; intentionally dim text (line numbers, inactive tabs) is left as
  -- is. 0 keeps tokyonight's exact colors with the Tokyo-Night palette.
  min_contrast = 3,
  transparent = false, -- Enable this to disable setting the background color
  terminal_colors = true, -- Configure the colors used when opening a `:terminal` in Neovim
  styles = {
    -- Style to be applied to different syntax groups
    -- Value is any valid attr-list value for `:help nvim_set_hl`
    comments = { italic = true },
    keywords = { italic = true },
    functions = {},
    variables = {},
    -- Background styles. Can be "dark", "transparent" or "normal"
    sidebars = "dark", -- style for sidebars, see below
    floats = "dark", -- style for floating windows
  },
  dim_inactive = false, -- dims inactive windows
  lualine_bold = false, -- When `true`, section headers in the lualine theme will be bold

  --- You can override specific color groups to use other groups or a hex color
  --- function will be called with a ColorScheme table
  ---@param colors noctalia.ColorScheme
  on_colors = function(colors) end,

  --- You can override specific highlights to use other groups or a hex color
  --- function will be called with a Highlights and ColorScheme table
  ---@param highlights noctalia.Highlights
  ---@param colors noctalia.ColorScheme
  on_highlights = function(highlights, colors) end,

  cache = true, -- When set to true, the theme will be cached for better performance

  ---@type table<string, boolean|{enabled:boolean}>
  plugins = {
    -- enable all plugins when not using lazy.nvim
    -- set to false to manually enable/disable plugins
    all = package.loaded.lazy == nil,
    -- uses your plugin manager to automatically enable needed plugins
    -- currently only lazy.nvim is supported
    auto = true,
    -- add any plugins here that you want to enable
    -- for all possible plugins, see lua/noctalia/groups
    -- telescope = true,
  },
}

---@type noctalia.Config
M.options = nil

---@param options? noctalia.Config
function M.setup(options)
  M.options = vim.tbl_deep_extend("force", {}, M.defaults, options or {})
end

--- Returns a copy of the options merged with `opts`: callers may add
--- per-load fields (such as `background`) without touching the defaults.
---@param opts? noctalia.Config
---@return noctalia.Config
function M.extend(opts)
  return vim.tbl_deep_extend("force", {}, M.options, opts or {})
end

setmetatable(M, {
  __index = function(_, k)
    if k == "options" then
      return M.defaults
    end
  end,
})

return M
