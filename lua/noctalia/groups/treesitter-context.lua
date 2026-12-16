-- Copied from tokyonight.nvim (lua/tokyonight/groups/treesitter-context.lua) with `tokyonight` renamed
-- to `noctalia`, Apache-2.0; see NOTICE. Overwritten by scripts/sync-groups.sh.
local Util = require("noctalia.util")

local M = {}

M.url = "https://github.com/nvim-treesitter/nvim-treesitter-context"

---@type noctalia.HighlightsFn
function M.get(c)
  -- stylua: ignore
  return {
    TreesitterContext = { bg = Util.blend_bg(c.fg_gutter, 0.8) },
  }
end

return M
