-- Modified from tokyonight.nvim (lua/tokyonight/groups/init.lua), Apache-2.0; see NOTICE.
local Config = require("noctalia.config")
local Util = require("noctalia.util")

local M = {}

-- Plugin (repo name) -> group file. Kept in sync with tokyonight.nvim by
-- scripts/sync-groups.sh; add entries for new group files below the upstream ones.
-- stylua: ignore
M.plugins = {
  ["aerial.nvim"]                   = "aerial",
  ["ale"]                           = "ale",
  ["alpha-nvim"]                    = "alpha",
  ["barbar.nvim"]                   = "barbar",
  ["blink.cmp"]                     = "blink",
  ["bufferline.nvim"]               = "bufferline",
  ["codeium.nvim"]                  = "codeium",
  ["copilot.lua"]                   = "copilot",
  ["dashboard-nvim"]                = "dashboard",
  ["flash.nvim"]                    = "flash",
  ["fzf-lua"]                       = "fzf",
  ["gitsigns.nvim"]                 = "gitsigns",
  ["grug-far.nvim"]                 = "grug-far",
  ["headlines.nvim"]                = "headlines",
  ["hop.nvim"]                      = "hop",
  ["indent-blankline.nvim"]         = "indent-blankline",
  ["indentmini.nvim"]               = "indentmini",
  ["lazy.nvim"]                     = "lazy",
  ["leap.nvim"]                     = "leap",
  ["lspsaga.nvim"]                  = "lspsaga",
  ["mini.animate"]                  = "mini_animate",
  ["mini.clue"]                     = "mini_clue",
  ["mini.completion"]               = "mini_completion",
  ["mini.cursorword"]               = "mini_cursorword",
  ["mini.deps"]                     = "mini_deps",
  ["mini.diff"]                     = "mini_diff",
  ["mini.files"]                    = "mini_files",
  ["mini.hipatterns"]               = "mini_hipatterns",
  ["mini.icons"]                    = "mini_icons",
  ["mini.indentscope"]              = "mini_indentscope",
  ["mini.jump"]                     = "mini_jump",
  ["mini.map"]                      = "mini_map",
  ["mini.notify"]                   = "mini_notify",
  ["mini.operators"]                = "mini_operators",
  ["mini.pick"]                     = "mini_pick",
  ["mini.starter"]                  = "mini_starter",
  ["mini.statusline"]               = "mini_statusline",
  ["mini.surround"]                 = "mini_surround",
  ["mini.tabline"]                  = "mini_tabline",
  ["mini.test"]                     = "mini_test",
  ["mini.trailspace"]               = "mini_trailspace",
  ["neo-tree.nvim"]                 = "neo-tree",
  ["neogit"]                        = "neogit",
  ["neotest"]                       = "neotest",
  ["noice.nvim"]                    = "noice",
  ["nvim-cmp"]                      = "cmp",
  ["nvim-dap"]                      = "dap",
  ["nvim-navic"]                    = "navic",
  ["nvim-notify"]                   = "notify",
  ["nvim-scrollbar"]                = "scrollbar",
  ["nvim-tree.lua"]                 = "nvim-tree",
  ["nvim-treesitter-context"]       = "treesitter-context",
  ["octo.nvim"]                     = "octo",
  ["rainbow-delimiters.nvim"]       = "rainbow",
  ["render-markdown.nvim"]          = "render-markdown",
  ["sidekick.nvim"]                 = "sidekick",
  ["snacks.nvim"]                   = "snacks",
  ["supermaven-nvim"]               = "supermaven", 
  ["telescope.nvim"]                = "telescope",
  ["trouble.nvim"]                  = "trouble",
  ["vim-gitgutter"]                 = "gitgutter",
  ["vim-glyph-palette"]             = "glyph-palette",
  ["vim-illuminate"]                = "illuminate",
  ["vim-sneak"]                     = "sneak",
  ["vimwiki"]                       = "vimwiki",
  ["which-key.nvim"]                = "which-key",
  ["yanky.nvim"]                    = "yanky"
}

local me = debug.getinfo(1, "S").source:sub(2)
me = vim.fn.fnamemodify(me, ":h")

function M.get_group(name)
  ---@type {get: noctalia.HighlightsFn, url: string}
  return Util.mod("noctalia.groups." .. name)
end

---@param colors noctalia.ColorScheme
---@param opts noctalia.Config
function M.get(name, colors, opts)
  local mod = M.get_group(name)
  return mod.get(colors, opts)
end

---@param colors noctalia.ColorScheme
---@param opts noctalia.Config
-- Palette slots whose text is dim on purpose, left alone by M.readable.
-- stylua: ignore
M.dim_slots = {
  "fg_gutter", "dark3", "dark5", "comment", "terminal_black", "border", "black",
  "bg", "bg_dark", "bg_dark1", "bg_highlight", "bg_float", "bg_sidebar", "bg_statusline", "bg_popup",
}

-- Groups drawing lines rather than text, often faded on purpose: left alone by M.readable.
M.line_patterns = { "Border", "Separator", "Split", "Indent", "Scroll" }

--- Moves the text color of every highlight that has both colors set until it has
--- `min` contrast against its own background. Text in a dim color (line numbers,
--- inactive tabs and statuslines) stays dim, text the same color as its
--- background stays hidden, and borders and separators keep their colors.
---@param groups noctalia.Highlights
---@param colors noctalia.ColorScheme
---@param min number
function M.readable(groups, colors, min)
  if min <= 0 then
    return
  end
  local lch = require("noctalia.oklch")
  local dim = {}
  for _, slot in ipairs(M.dim_slots) do
    if type(colors[slot]) == "string" then
      dim[colors[slot]:lower()] = true
    end
  end
  local function hex(v)
    return type(v) == "string" and v:match("^#%x%x%x%x%x%x$") and v:lower() or nil
  end
  local function line(name)
    for _, pattern in ipairs(M.line_patterns) do
      if name:find(pattern, 1, true) then
        return true
      end
    end
  end
  for name, hl in pairs(groups) do
    local fg, bg = hex(hl.fg), hex(hl.bg)
    if fg and bg and fg ~= bg and not dim[fg] and not hl.reverse and not hl.link and not line(name) then
      hl.fg = lch.ensure_contrast(fg, { bg }, min)
    end
  end
end

function M.setup(colors, opts)
  local groups = {
    base = true,
    kinds = true,
    semantic_tokens = true,
    treesitter = true,
  }

  if opts.plugins.all then
    for _, group in pairs(M.plugins) do
      groups[group] = true
    end
  elseif opts.plugins.auto and package.loaded.lazy then
    local plugins = require("lazy.core.config").plugins
    for plugin, group in pairs(M.plugins) do
      if plugins[plugin] then
        groups[group] = true
      end
    end

    -- special case for mini.nvim
    if plugins["mini.nvim"] then
      for _, group in pairs(M.plugins) do
        if group:find("^mini_") then
          groups[group] = true
        end
      end
    end
  end

  -- manually enable/disable plugins
  for plugin, group in pairs(M.plugins) do
    local use = opts.plugins[group]
    use = use == nil and opts.plugins[plugin] or use
    if use ~= nil then
      if type(use) == "table" then
        use = use.enabled
      end
      groups[group] = use or nil
    end
  end

  local names = vim.tbl_keys(groups)
  table.sort(names)

  local cache_key = opts.background
  local cache = opts.cache and Util.cache.read(cache_key)

  local inputs = {
    colors = colors,
    plugins = names,
    version = Config.version,
    groups = Util.groups_fingerprint(),
    opts = {
      transparent = opts.transparent,
      styles = opts.styles,
      dim_inactive = opts.dim_inactive,
      min_contrast = opts.min_contrast,
    },
  }

  local ret = cache and vim.deep_equal(inputs, cache.inputs) and cache.groups

  if not ret then
    ret = {}
    -- merge highlights
    for group in pairs(groups) do
      for k, v in pairs(M.get(group, colors, opts)) do
        ret[k] = v
      end
    end
    Util.resolve(ret)
    M.readable(ret, colors, opts.min_contrast or 0)
    if opts.cache then
      Util.cache.write(cache_key, { groups = ret, inputs = inputs })
    end
  end
  opts.on_highlights(ret, colors)

  return ret, groups
end

return M
