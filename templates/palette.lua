-- Noctalia palette for noctalia.nvim, rendered by Noctalia on every palette or
-- mode change: do not edit, it is rewritten. The same file ships as
-- templates/palette.lua in noctalia.nvim and as palette.lua in the
-- neovim-noctalia community template, so keep the two identical.
return {
  mode = "{{ mode }}",
  dark = {
<* for name, value in colors *>
    ["{{ name }}"] = "{{ value.dark.hex }}",
<* endfor *>
  },
  light = {
<* for name, value in colors *>
    ["{{ name }}"] = "{{ value.light.hex }}",
<* endfor *>
  },
}
