-- Copied from tokyonight.nvim (lua/tokyonight/groups/mini_hipatterns.lua) with `tokyonight` renamed
-- to `noctalia`, Apache-2.0; see NOTICE. Overwritten by scripts/sync-groups.sh.
local M = {}

M.url = "https://github.com/echasnovski/mini.hipatterns"

---@type noctalia.HighlightsFn
function M.get(c)
  -- stylua: ignore
  return {
    MiniHipatternsFixme = { fg = c.black, bg = c.error, bold = true },
    MiniHipatternsHack  = { fg = c.black, bg = c.warning, bold = true },
    MiniHipatternsNote  = { fg = c.black, bg = c.hint, bold = true },
    MiniHipatternsTodo  = { fg = c.black, bg = c.info, bold = true },
  }
end

return M
