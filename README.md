# noctalia.nvim

A Neovim colorscheme that follows [Noctalia](https://github.com/noctalia-dev/noctalia). Automatically switch between palettes and dark/light modes in Neovim.

It is built on [tokyonight.nvim](https://github.com/folke/tokyonight.nvim) highlight groups, so it covers the same editor UI, Treesitter, LSP and plugin integrations (mini.nvim, blink.cmp, snacks, telescope, dap, render-markdown and many more). With Noctalia **Tokyo-Night** palette you get tokyonight.nvim night and day styles (exactly, with `min_contrast = 0`). Any other palette, including ones generated from a wallpaper, keeps tokyonight structure in that palette colors.

<table width="100%">
  <tr>
    <th>Noctalia (dark)</th>
    <th>Noctalia (light)</th>
  </tr>
  <tr>
    <td width="50%"><img src="screenshots/noctalia-dark.png" /></td>
    <td width="50%"><img src="screenshots/noctalia-light.png" /></td>
  </tr>
  <tr>
    <th>Tokyo-Night (dark)</th>
    <th>Tokyo-Night (light)</th>
  </tr>
  <tr>
    <td width="50%"><img src="screenshots/tokyo-night-dark.png" /></td>
    <td width="50%"><img src="screenshots/tokyo-night-light.png" /></td>
  </tr>
</table>

<details>
<summary>More Noctalia palettes</summary>

<table width="100%">
  <tr>
    <th>Catppuccin (dark)</th>
    <th>Catppuccin (light)</th>
  </tr>
  <tr>
    <td width="50%"><img src="screenshots/catppuccin-dark.png" /></td>
    <td width="50%"><img src="screenshots/catppuccin-light.png" /></td>
  </tr>
  <tr>
    <th>Gruvbox (dark)</th>
    <th>Gruvbox (light)</th>
  </tr>
  <tr>
    <td width="50%"><img src="screenshots/gruvbox-dark.png" /></td>
    <td width="50%"><img src="screenshots/gruvbox-light.png" /></td>
  </tr>
  <tr>
    <th>Kanagawa (dark)</th>
    <th>Kanagawa (light)</th>
  </tr>
  <tr>
    <td width="50%"><img src="screenshots/kanagawa-dark.png" /></td>
    <td width="50%"><img src="screenshots/kanagawa-light.png" /></td>
  </tr>
  <tr>
    <th>Nord (dark)</th>
    <th>Nord (light)</th>
  </tr>
  <tr>
    <td width="50%"><img src="screenshots/nord-dark.png" /></td>
    <td width="50%"><img src="screenshots/nord-light.png" /></td>
  </tr>
</table>

</details>

## Requirements

- Neovim 0.10 or newer
- Noctalia 5, with `pkill` (procps) for live reload

## Setup

1. Install the plugin and load the colorscheme, as early as possible in your config.

   With `vim.pack`:

   ```lua
   vim.pack.add({ "https://github.com/hosaka/noctalia.nvim" })
   require("noctalia").setup({}) -- optional, see Configuration
   vim.cmd.colorscheme("noctalia")
   ```

   With lazy.nvim, in `lua/plugins/noctalia.lua`:

   ```lua
   return {
     "hosaka/noctalia.nvim",
     lazy = false,
     priority = 1000,
     opts = {},
     config = function(_, opts)
       require("noctalia").setup(opts)
       vim.cmd.colorscheme("noctalia")
     end,
   }
   ```

2. Enable **neovim-noctalia** in Noctalia **Settings -> Templates -> Community Templates**. Noctalia renders the palette to `~/.local/state/nvim/noctalia/palette.lua` and signals Neovim, which switches over. From then on, every palette or mode change in Noctalia reaches all running Neovim sessions.

3. Check the setup with `:checkhealth noctalia`.

Without the community template, register the plugin's own copy of the template with `:Noctalia install`. It writes `~/.config/noctalia/noctalia.nvim.toml`, which Noctalia picks up on its own and `:Noctalia uninstall` removes it. Or put this in any `.toml` file in `~/.config/noctalia/`, with the path to where your plugin manager installed noctalia.nvim:

```toml
[theme.templates.user.noctalia-nvim]
input_path = '~/.local/share/nvim/site/pack/core/opt/noctalia.nvim/templates/palette.lua'
output_path = '$XDG_STATE_HOME/nvim/noctalia/palette.lua'
post_hook = 'pkill -SIGUSR1 -x nvim || true'
```

Until Noctalia has rendered a palette, the colorscheme uses tokyonight's own night and day colors.

Don't enable the `lazyvim` community template alongside `noctalia.nvim`: it writes its own `colors/noctalia.lua` into your config, which shadows this plugin. The `neovim` community template (using `RRethy/base16-nvim`) would also fight over the same highlights.

## Configuration

`setup()` is optional. These are the defaults, the options from `styles` and below work as they do in tokyonight.nvim.

```lua
require("noctalia").setup({
  -- Palette file Noctalia renders (default: stdpath("state") .. "/noctalia/palette.lua")
  palette_path = nil,
  -- Set 'background' whenever Noctalia switches between dark and light.
  -- `:set background=light` still works until Noctalia next switch.
  follow_mode = true,
  -- Reload when Noctalia template hook sends SIGUSR1.
  live_reload = true,
  -- Minimum contrast for text. Colors below it are darkened or lightened until they reach it.
  -- 0 keeps tokyonight.nvim exact colors with the Tokyo-Night palette from Noctalia.
  min_contrast = 3,
  transparent = false,
  terminal_colors = true, -- :terminal uses Noctalia ANSI colors
  styles = {
    comments = { italic = true },
    keywords = { italic = true },
    functions = {},
    variables = {},
    sidebars = "dark", -- "dark", "transparent" or "normal"
    floats = "dark",
  },
  dim_inactive = false,
  lualine_bold = false,
  on_colors = function(colors) end,
  on_highlights = function(highlights, colors) end,
  cache = true,
  plugins = {
    all = package.loaded.lazy == nil, -- all integrations unless lazy.nvim can tell which plugins you use
    auto = true,
  },
})
```

Themes for lualine (`theme = "noctalia"`), barbecue and lightline follow the active palette too.

With `NVIM_APPNAME` set, Neovim state directory differs: run `:Noctalia install`, which writes the right path, or set `palette_path` to match the templated `output_path`.

## Wallpaper palettes

Syntax colors come mostly from the palette's 16 ANSI colors. For palettes generated from a wallpaper, Noctalia default `terminal_colors = "palette"` takes those from the wallpapers accents, so "red" or "green" may not be red or green. Set this in your Noctalia config for recognisable hues:

```toml
[theme]
terminal_colors = "standard"
```

## How the palette is built

Noctalia renders `templates/palette.lua` into a data file holding every color token for both modes. tokyonight.nvim groups expect its ~30 named colors, this is driven by `lua/noctalia/transfer.lua`:

- `bg`, `fg` and the six accents come from Noctalia `surface`, `on_surface` and ANSI colors (normal, or bright when the normal color contrast is far from tokyonight).
- Grays such as `comment`, `fg_dark` and `bg_highlight` sit at the same place on Noctalia background-to-foreground ramp as they do in tokyonight.
- Extra hues such as `orange`, `teal`, `purple` and the blue shades move with their neighbouring accents: the six accents define how lightness, chroma and hue shift between tokyonight and Noctalia.
- Syntax colors with less than `min_contrast` (3:1) against the editor or popup background are darkened or lightened until they reach it, and so is any highlight text against its own background (such as inline code or a modified tab). Pale palettes like Nord's light one need this most. Readability comes before matching tokyonight precisely.

## Commands

| Command                | Does                                                         |
| ---------------------- | ------------------------------------------------------------ |
| `:Noctalia install[!]` | Registers the template with Noctalia (`!` overwrites)        |
| `:Noctalia uninstall`  | Removes the file `install` wrote                             |
| `:Noctalia reload`     | Re-reads the palette and re-applies the colorscheme          |

## Adding a plugin

Each integration is a file in `lua/noctalia/groups/` returning `M.url` and `M.get(c, opts)`, plus an entry in `M.plugins` in `lua/noctalia/groups/init.lua`. `scripts/sync-groups.sh` pulls new and updated group files from tokyonight.nvim and lists plugin entries to add.

## Development

```sh
tests/run.sh                                     # headless test suite
TOKYONIGHT=path/to/tokyonight.nvim tests/run.sh  # also compare with tokyonight highlights
scripts/sync-groups.sh [path/to/tokyonight.nvim] # sync highlight groups from tokyonight.nvim
scripts/screenshots.sh [path/to/mini.nvim]       # regenerate screenshots/
```

## Mirrors
This repository is hosted on <img src="https://codeberg.org/delightful-commons/delightful-humane-design/raw/branch/main/logo/forgejo.svg" width="16"/>[Forgejo](https://code.hosaka.cc/hosaka/noctalia.nvim) which mirrors to the following git forges:
- [<img src="https://codeberg.org/delightful-commons/delightful-humane-design/raw/branch/main/logo/codeberg.svg" width="16"/>](https://codeberg.org/hosaka/noctalia.nvim) - https://codeberg.org/hosaka/noctalia.nvim
- [<img src="https://codeberg.org/delightful-commons/delightful-humane-design/raw/branch/main/logo/github.svg" width="16"/>](https://github.com/hosaka/noctalia.nvim) - https://github.com/hosaka/noctalia.nvim

## License

Apache-2.0. Highlight groups, color derivations and themes come from tokyonight.nvim by Folke Lemaitre. See [NOTICE](NOTICE).
