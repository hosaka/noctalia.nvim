# noctalia.nvim

<a href="https://dotfyle.com/plugins/hosaka/noctalia.nvim">
	<img src="https://dotfyle.com/plugins/hosaka/noctalia.nvim/shield?style=flat" />
</a>

A Neovim colorscheme that follows [Noctalia](https://github.com/noctalia-dev/noctalia). Automatically switch between palettes and dark/light modes in Neovim.

It is built on [tokyonight.nvim](https://github.com/folke/tokyonight.nvim) highlight groups, so it covers the same editor UI, Treesitter, LSP and plugin integrations (mini.nvim, blink.cmp, snacks, telescope, dap, render-markdown and many more). With Noctalia **Tokyo-Night** palette you get tokyonight.nvim night and day styles (exactly, with `min_contrast = 0`). Any other palette, including ones generated from a wallpaper, keeps tokyonight structure in that palette colors.

<table width="100%">
  <tr>
    <th>Noctalia (dark)</th>
    <th>Noctalia (light)</th>
  </tr>
  <tr>
    <td width="50%"><img alt="noctalia-dark" src="https://github.com/user-attachments/assets/a87d4f41-df42-417f-a5a4-793d881a3c24" /></td>
    <td width="50%"><img alt="noctalia-light" src="https://github.com/user-attachments/assets/cbf72228-f7b0-4c5c-bd43-42f7cd9b5351" /></td>
  </tr>
  <tr>
    <th>Tokyo-Night (dark)</th>
    <th>Tokyo-Night (light)</th>
  </tr>
  <tr>
    <td width="50%"><img alt="tokyo-night-dark" src="https://github.com/user-attachments/assets/1c0580c0-1610-4c2b-bcbb-60ed971c98a6" /></td>
    <td width="50%"><img alt="tokyo-night-light" src="https://github.com/user-attachments/assets/27ef1ced-bc9c-438d-bb77-2a5af70286cf" /></td>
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
    <td width="50%"><img alt="catppuccin-dark" src="https://github.com/user-attachments/assets/4466db7f-f1b8-4d9b-a8f2-8d03ecec4ee5" /></td>
    <td width="50%"><img alt="catppuccin-light" src="https://github.com/user-attachments/assets/3a22c395-af57-4b0d-8641-827b023e2090" /></td>
  </tr>
  <tr>
    <th>Gruvbox (dark)</th>
    <th>Gruvbox (light)</th>
  </tr>
  <tr>
    <td width="50%"><img alt="gruvbox-dark" src="https://github.com/user-attachments/assets/05ce229b-a5a2-4cb4-834b-ac17850bb4e6" /></td>
    <td width="50%"><img alt="gruvbox-light" src="https://github.com/user-attachments/assets/ed3c5368-54f8-4ec9-ad48-624c7a345c83" /></td>
  </tr>
  <tr>
    <th>Kanagawa (dark)</th>
    <th>Kanagawa (light)</th>
  </tr>
  <tr>
    <td width="50%"><img alt="kanagawa-dark" src="https://github.com/user-attachments/assets/8982435c-36e5-47c4-af53-f0f6e79e2260" /></td>
    <td width="50%"><img alt="kanagawa-light" src="https://github.com/user-attachments/assets/e3bb3f68-498a-46cd-bb93-61b579cffb41" /></td>
  </tr>
  <tr>
    <th>Nord (dark)</th>
    <th>Nord (light)</th>
  </tr>
  <tr>
    <td width="50%"><img alt="nord-dark" src="https://github.com/user-attachments/assets/0a932b97-14ae-4fda-8bc2-6a8cd0594697" /></td>
    <td width="50%"><img alt="nord-light" src="https://github.com/user-attachments/assets/e70636b6-a9e1-4c67-8ca6-cbf2ee4efbc0" /></td>
  </tr>
</table>

</details>

## Requirements

- Neovim 0.10 or newer
- Noctalia 5
- `pkill` (procps), only for [live reload](#live-reload)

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

2. Enable **neovim-palette** in Noctalia **Settings -> Templates -> Community Templates**. Noctalia renders the palette to `~/.local/state/nvim/noctalia/palette.lua`.

3. Run `:Noctalia reload` in Neovim to load the palette, or restart Neovim. The community template does not signal Neovim, so do this after each change in Noctalia, or set up [live reload](#live-reload).

4. Check the setup with `:checkhealth noctalia`.

Until Noctalia has rendered a palette, the colorscheme uses tokyonight's own night and day colors.

Don't enable the `lazyvim` community template alongside `noctalia.nvim`: it writes its own `colors/noctalia.lua` into your config, which shadows this plugin. The `neovim` community template (using `RRethy/base16-nvim`) would also fight over the same highlights.

## Live reload

Run `:Noctalia install` to set up live reload. With it, every palette or mode change in Noctalia reaches all running Neovim sessions using `pkill`.

The command writes `~/.config/noctalia/neovim-palette.toml`, which Noctalia picks up on its own, and `:Noctalia uninstall` removes it. The file adds a user template that renders nothing and only has a hook. Noctalia runs the hook after the community template writes the palette.

You can also put this in any `.toml` file in `~/.config/noctalia/`:

```toml
[theme.templates.user.neovim-palette]
input_path = '$XDG_STATE_HOME/noctalia/community-templates/neovim-palette/palette.lua'
post_hook = 'pkill -SIGUSR1 -x nvim || true'
```

The entry has no `output_path`, so Noctalia renders nothing for it. The `input_path` line must stay, because Noctalia ignores an entry without one.

The hook sends SIGUSR1 to every `nvim` process you own. noctalia.nvim reloads the palette in the sessions where it is the active colorscheme. If you have other SIGUSR1 handlers in neovim they will also be triggered.

## Configuration

`setup()` is optional. These are the defaults, the options from `styles` and below work as they do in tokyonight.nvim.

```lua
require("noctalia").setup({
  -- Palette file Noctalia renders (default: stdpath("state") .. "/noctalia/palette.lua")
  palette_path = nil,
  -- Set 'background' whenever Noctalia switches between dark and light.
  -- `:set background=light` still works until Noctalia next switch.
  follow_mode = true,
  -- Reload on SIGUSR1, which the `:Noctalia install` template hook sends (see Live reload).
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

With `NVIM_APPNAME` set, Neovim state directory differs: set `palette_path` to the file the community template writes, `vim.fn.expand("~/.local/state/nvim/noctalia/palette.lua")`.

## Wallpaper palettes

Syntax colors come mostly from the palette's 16 ANSI colors. For palettes generated from a wallpaper, Noctalia default `terminal_colors = "palette"` takes those from the wallpapers accents, so "red" or "green" may not be red or green. Set this in your Noctalia config for recognisable hues:

```toml
[theme]
terminal_colors = "standard"
```

## How the palette is built

Noctalia renders the community template's `palette.lua` (kept here as `templates/palette.lua`) into a data file holding every color token for both modes. tokyonight.nvim groups expect its ~30 named colors, this is driven by `lua/noctalia/transfer.lua`:

- `bg`, `fg` and the six accents come from Noctalia `surface`, `on_surface` and ANSI colors (normal, or bright when the normal color contrast is far from tokyonight).
- Grays such as `comment`, `fg_dark` and `bg_highlight` sit at the same place on Noctalia background-to-foreground ramp as they do in tokyonight.
- Extra hues such as `orange`, `teal`, `purple` and the blue shades move with their neighbouring accents: the six accents define how lightness, chroma and hue shift between tokyonight and Noctalia.
- Syntax colors with less than `min_contrast` (3:1) against the editor or popup background are darkened or lightened until they reach it, and so is any highlight text against its own background (such as inline code or a modified tab). Pale palettes like Nord's light one need this most. Readability comes before matching tokyonight precisely.

## Commands

| Command                | Does                                                         |
| ---------------------- | ------------------------------------------------------------ |
| `:Noctalia install[!]` | Sets up live reload in Noctalia (`!` overwrites)             |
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
