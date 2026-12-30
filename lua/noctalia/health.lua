local M = {}

local function age(sec)
  if sec < 120 then
    return ("%ds"):format(sec)
  elseif sec < 7200 then
    return ("%dm"):format(sec / 60)
  elseif sec < 172800 then
    return ("%dh"):format(sec / 3600)
  end
  return ("%dd"):format(sec / 86400)
end

function M.check()
  local h = vim.health
  local uv = vim.uv or vim.loop
  local opts = require("noctalia.config").extend()
  local source = require("noctalia.source")
  local noctalia = require("noctalia")
  local root = require("noctalia.util").root

  h.start("noctalia.nvim")
  if vim.fn.has("nvim-0.10") == 1 then
    h.ok("Neovim " .. tostring(vim.version()))
  else
    h.error("Neovim 0.10 or newer is required")
  end

  if vim.g.colors_name == noctalia.name then
    h.ok(("colorscheme `noctalia` is active, background `%s`"):format(vim.o.background))
  else
    h.warn(("the active colorscheme is `%s`"):format(tostring(vim.g.colors_name)), "Run `:colorscheme noctalia`")
  end

  local schemes = vim.api.nvim_get_runtime_file("colors/noctalia.lua", true)
  if schemes[1] and vim.fs.normalize(schemes[1]) ~= vim.fs.normalize(root .. "/colors/noctalia.lua") then
    h.error(
      ("`:colorscheme noctalia` loads %s instead of this plugin"):format(schemes[1]),
      "Remove that file; Noctalia's `lazyvim` community template writes one there"
    )
  end

  h.start("Palette")
  local path = source.path(opts)
  local data, err = source.read(path)
  if data then
    local stat = assert(uv.fs_stat(path))
    h.ok(("%s (updated %s ago)"):format(path, age(os.time() - stat.mtime.sec)))
    h.ok(("Noctalia mode: `%s`%s"):format(data.mode, opts.follow_mode and ", followed" or ", not followed"))
  elseif err == "missing" then
    h.warn(
      ("no palette at %s: using tokyonight's own colors"):format(path),
      "Enable `neovim-palette` in Noctalia Settings -> Templates"
    )
  else
    h.error(("invalid palette at %s: %s"):format(path, err))
  end

  h.start("Noctalia")
  if vim.fn.executable("noctalia") == 1 then
    h.ok("`noctalia` found in PATH")
  else
    h.warn("`noctalia` not found in PATH")
  end

  -- First Noctalia config file that contains `needle`, and its text.
  local dir = noctalia.noctalia_config_dir()
  local function config_with(needle)
    if not uv.fs_stat(dir) then
      return
    end
    for name, kind in vim.fs.dir(dir) do
      if kind == "file" and name:match("%.toml$") then
        local ok, text = pcall(require("noctalia.util").read, dir .. "/" .. name)
        if ok and text:find(needle, 1, true) then
          return dir .. "/" .. name, text
        end
      end
    end
  end
  -- A user template set up by hand renders the plugin's own copy of the template.
  local manual, manual_text = config_with(vim.fs.normalize(root .. "/templates/palette.lua"))

  local enabled = noctalia.community_templates()
  local community = vim.tbl_contains(enabled, noctalia.community_id)
  if community then
    local cached = noctalia.noctalia_state_dir() .. "/community-templates/" .. noctalia.community_id .. "/template.toml"
    if uv.fs_stat(cached) then
      h.ok(("community template `%s` is enabled"):format(noctalia.community_id))
    else
      h.warn(
        ("community template `%s` is enabled but not downloaded yet"):format(noctalia.community_id),
        "Check that Noctalia is running and online"
      )
    end
    if vim.fs.normalize(path) ~= noctalia.community_palette_path() then
      h.error(
        ("the community template writes %s, but the plugin reads %s"):format(noctalia.community_palette_path(), path),
        ("Set `palette_path = %q` in setup()"):format(noctalia.community_palette_path())
      )
    end
    if manual then
      h.info(("%s renders the palette too"):format(manual))
    end
  elseif manual then
    h.ok(("%s renders the palette"):format(manual))
  else
    h.warn("Noctalia does not render the palette", "Enable `neovim-palette` in Noctalia Settings -> Templates")
  end

  for _, id in ipairs({ "neovim", "lazyvim" }) do
    if vim.tbl_contains(enabled, id) then
      h.warn(
        ("community template `%s` is enabled too: it sets Neovim's colors as well"):format(id),
        "Disable it in Noctalia Settings -> Templates"
      )
    end
  end

  -- The community template sends no signal: the user template from `:Noctalia install` does,
  -- and so can a user template set up by hand.
  local hook = config_with(("[theme.templates.user.%s]"):format(noctalia.user_id))
  if not hook and manual_text and manual_text:find("SIGUSR1", 1, true) then
    hook = manual
  end

  if not opts.live_reload then
    h.info("live reload is disabled (`live_reload = false`)")
  elseif not hook then
    h.info(
      "no live reload: run `:Noctalia install` to have Noctalia signal Neovim,"
        .. " or `:Noctalia reload` after each palette or mode change"
    )
  elseif vim.fn.executable("pkill") == 1 then
    h.ok(("live reload on SIGUSR1 (hook in %s, `pkill` found)"):format(hook))
  else
    h.warn("`pkill` not found: Noctalia's post_hook cannot signal Neovim", "Install procps")
  end
end

return M
