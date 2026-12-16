-- Copied from tokyonight.nvim (lua/tokyonight/groups/mini_cursorword.lua) with `tokyonight` renamed
-- to `noctalia`, Apache-2.0; see NOTICE. Overwritten by scripts/sync-groups.sh.
local M = {}

M.url = "https://github.com/echasnovski/mini.cursorword"

---@type noctalia.HighlightsFn
function M.get(c)
  -- stylua: ignore
  return {
    MiniCursorword        = { bg = c.fg_gutter },
    MiniCursorwordCurrent = { bg = c.fg_gutter },
  }
end

return M
