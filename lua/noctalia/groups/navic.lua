-- Copied from tokyonight.nvim (lua/tokyonight/groups/navic.lua) with `tokyonight` renamed
-- to `noctalia`, Apache-2.0; see NOTICE. Overwritten by scripts/sync-groups.sh.
local M = {}

M.url = "https://github.com/SmiteshP/nvim-navic"

---@type noctalia.HighlightsFn
function M.get(c, opts)
  -- stylua: ignore
  local ret = {
    NavicSeparator = { fg = c.fg, bg = c.none },
    NavicText      = { fg = c.fg, bg = c.none },
  }
  require("noctalia.groups.kinds").kinds(ret, "NavicIcons%s")
  return ret
end

return M
