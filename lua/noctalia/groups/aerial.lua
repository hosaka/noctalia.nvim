-- Copied from tokyonight.nvim (lua/tokyonight/groups/aerial.lua) with `tokyonight` renamed
-- to `noctalia`, Apache-2.0; see NOTICE. Overwritten by scripts/sync-groups.sh.
local M = {}

M.url = "https://github.com/stevearc/aerial.nvim"

---@type noctalia.HighlightsFn
function M.get(c, opts)
  -- stylua: ignore
  local ret = {
    AerialNormal = { fg = c.fg, bg = c.none },
    AerialGuide  = { fg = c.fg_gutter },
    AerialLine   = "LspInlayHint",
  }
  require("noctalia.groups.kinds").kinds(ret, "Aerial%sIcon")
  return ret
end

return M
