-- Copied from tokyonight.nvim (lua/tokyonight/groups/dap.lua) with `tokyonight` renamed
-- to `noctalia`, Apache-2.0; see NOTICE. Overwritten by scripts/sync-groups.sh.
local Util = require("noctalia.util")

local M = {}

M.url = "https://github.com/mfussenegger/nvim-dap"

---@type noctalia.HighlightsFn
function M.get(c, opts)
  -- stylua: ignore
  return {
    DapStoppedLine = { bg = Util.blend_bg(c.warning, 0.1) }, -- Used for "Warning" diagnostic virtual text
  }
end

return M
