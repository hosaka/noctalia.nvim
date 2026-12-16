-- Copied from tokyonight.nvim (lua/tokyonight/groups/vimwiki.lua) with `tokyonight` renamed
-- to `noctalia`, Apache-2.0; see NOTICE. Overwritten by scripts/sync-groups.sh.
local M = {}

M.url = "https://github.com/vimwiki/vimwiki"

---@type noctalia.HighlightsFn
function M.get(c, opts)
  -- stylua: ignore
  local ret = {
    VimwikiLink = { fg = c.blue, bg = c.none },
    VimwikiHeaderChar = { fg = c.yellow, bg = c.none },
    VimwikiHR = { fg = c.yellow, bg = c.none },
    VimwikiList = { fg = c.orange, bg = c.none },
    VimwikiTag = { fg = c.green, bg = c.none },
    VimwikiMarkers = { fg = c.blue, bg = c.none },
  }
  for i, color in ipairs(c.rainbow) do
    ret["VimwikiHeader" .. i] = { fg = color, bg = c.none, bold = true }
  end
  return ret
end

return M
