-- Screenshot scene, run by scripts/screenshots/ui.lua in the plugin's root directory:
-- transfer.lua mid-edit with a completion menu, README.md in an inactive split.
local o = ...
vim.opt.rtp:prepend(o.mini)
vim.opt.rtp:prepend(o.plugin)
-- Parsers and queries for fenced code in README.md (bash), after Neovim's own runtime so
-- the bundled Lua and Markdown parsers keep precedence.
for _, path in ipairs(o.rtp_append or {}) do
  vim.opt.rtp:append(path)
end
vim.treesitter.language.register("bash", { "sh" })

vim.o.termguicolors = true
vim.o.number = true
vim.o.cursorline = true
vim.o.signcolumn = "yes"
vim.o.showtabline = 2
vim.o.laststatus = 3
vim.o.splitright = true
vim.o.showmode = false
vim.o.cmdheight = 0
vim.o.wrap = false
vim.o.fillchars = "eob: "
vim.o.completeopt = "menuone,noinsert"
vim.o.pumheight = 8
vim.opt.shortmess:append("I")

require("mini.icons").setup()
require("mini.statusline").setup({
  content = {
    -- The default layout, with the file path relative to the working directory.
    active = function()
      local S = MiniStatusline
      local mode, mode_hl = S.section_mode({ trunc_width = 120 })
      return S.combine_groups({
        { hl = mode_hl, strings = { mode } },
        { hl = "MiniStatuslineDevinfo", strings = { S.section_git({}), S.section_diff({}) } },
        "%<",
        { hl = "MiniStatuslineFilename", strings = { "%f%m%r" } },
        "%=",
        { hl = "MiniStatuslineFileinfo", strings = { S.section_fileinfo({}) } },
        { hl = mode_hl, strings = { S.section_searchcount({}), S.section_location({}) } },
      })
    end,
  },
})
require("mini.tabline").setup()
require("mini.diff").setup({
  source = require("mini.diff").gen_source.none(),
  view = { style = "sign", signs = { add = "▎", change = "▎", delete = "▁" } },
})

require("noctalia").setup({ palette_path = o.palette, cache = false, follow_mode = false, dim_inactive = true })
vim.o.background = o.background
vim.cmd.colorscheme("noctalia")

vim.cmd.edit("lua/noctalia/transfer.lua")
local buf = vim.api.nvim_get_current_buf()
MiniDiff.set_ref_text(buf, vim.api.nvim_buf_get_lines(buf, 0, -1, false))
-- 1-based number of the first line starting with `prefix`.
local function line_of(prefix)
  for i, l in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
    if vim.startswith(l, prefix) then
      return i
    end
  end
  error("transfer.lua has no line starting with: " .. prefix)
end
-- An edited comment, a removed blank line and a line being typed.
local l = line_of("  -- The neighbouring accents")
vim.api.nvim_buf_set_lines(
  buf,
  l - 1,
  l,
  false,
  { "  -- The accents on either side of d's hue: A before it, B after it." }
)
l = line_of("--- Builds a tokyonight-shaped palette") -- the blank line before its doc comment
vim.api.nvim_buf_set_lines(buf, l - 2, l - 1, false, {})
l = line_of('  local ref = require("noctalia.reference")')
vim.api.nvim_buf_set_lines(buf, l, l, false, { "  local contrast = lch." })

vim.fn.setreg("/", "\\<warp\\>")
vim.o.hlsearch = true

vim.cmd("vsplit README.md")
vim.treesitter.start()
vim.api.nvim_win_set_width(0, 64)
local top = vim.fn.search("^## How the palette is built", "n") - 1
vim.fn.winrestview({ topline = top, lnum = top + 1 })
vim.cmd("wincmd p")
vim.fn.winrestview({ topline = l - 24, lnum = l + 1, col = 22 })

local items = {}
for _, name in ipairs({ "contrast", "distance", "hex_to_oklab", "hex_to_oklch", "hue_delta", "oklch_to_hex" }) do
  local icon, hl = MiniIcons.get("lsp", "function")
  items[#items + 1] =
    { word = name, abbr = name, kind = icon .. " function", kind_hlgroup = hl, menu = "noctalia.oklch" }
end
vim.keymap.set("i", "<F2>", function()
  vim.fn.complete(vim.fn.col("."), items)
end)
