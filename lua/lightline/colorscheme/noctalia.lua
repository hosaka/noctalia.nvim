-- Modified from tokyonight.nvim (lua/lightline/colorscheme/tokyonight.lua), Apache-2.0; see NOTICE.
local colors = require("noctalia.colors").setup()

local noctalia = {}

noctalia.normal = {
  left = { { colors.black, colors.blue }, { colors.blue, colors.fg_gutter } },
  middle = { { colors.fg, colors.bg_statusline } },
  right = { { colors.black, colors.blue }, { colors.blue, colors.fg_gutter } },
  error = { { colors.black, colors.error } },
  warning = { { colors.black, colors.warning } },
}

noctalia.insert = {
  left = { { colors.black, colors.green }, { colors.blue, colors.bg } },
}

noctalia.visual = {
  left = { { colors.black, colors.magenta }, { colors.blue, colors.bg } },
}

noctalia.replace = {
  left = { { colors.black, colors.red }, { colors.blue, colors.bg } },
}

noctalia.inactive = {
  left = { { colors.blue, colors.bg_statusline }, { colors.dark3, colors.bg } },
  middle = { { colors.fg_gutter, colors.bg_statusline } },
  right = { { colors.fg_gutter, colors.bg_statusline }, { colors.dark3, colors.bg } },
}

noctalia.tabline = {
  left = { { colors.dark3, colors.bg_highlight }, { colors.dark3, colors.bg } },
  middle = { { colors.fg_gutter, colors.bg_statusline } },
  right = { { colors.fg_gutter, colors.bg_statusline }, { colors.dark3, colors.bg } },
  tabsel = { { colors.blue, colors.fg_gutter }, { colors.dark3, colors.bg } },
}

return noctalia
