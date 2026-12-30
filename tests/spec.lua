-- Headless test suite, run through tests/run.sh.
local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")
vim.opt.rtp:prepend(root)

local fixtures = root .. "/tests/fixtures"
local tmp = vim.fn.tempname()
vim.fn.mkdir(tmp, "p")

local lch = require("noctalia.oklch")
local noctalia = require("noctalia")

local passed, failed = 0, 0
local function test(name, fn)
  local ok, err = xpcall(fn, debug.traceback)
  if ok then
    passed = passed + 1
    print("ok   " .. name)
  else
    failed = failed + 1
    print("FAIL " .. name .. "\n" .. err)
  end
end

local function eq(got, want, what)
  if got ~= want then
    error(("%s: expected %s, got %s"):format(what or "value", vim.inspect(want), vim.inspect(got)), 2)
  end
end

local function hex(n)
  return n and ("#%06x"):format(n) or nil
end

local function normal_bg()
  return hex(vim.api.nvim_get_hl(0, { name = "Normal" }).bg)
end

local function fixture(name)
  return dofile(fixtures .. "/" .. name .. ".lua")
end

local function copy(src, dst)
  require("noctalia.util").write(dst, require("noctalia.util").read(src))
end

test("transfer reproduces tokyonight's palettes from Noctalia's Tokyo-Night palette", function()
  local data, ref = fixture("tokyo-night"), require("noctalia.reference")
  local transfer = require("noctalia.transfer")
  for _, bg in ipairs({ "dark", "light" }) do
    local out = transfer.palette(data[bg], bg)
    local slots = vim.list_extend({ "bg", "fg", "fg_dark", "terminal_black" }, transfer.accents)
    vim.list_extend(slots, transfer.grays)
    for _, slot in ipairs(vim.list_extend(slots, transfer.extras)) do
      local a, b = slot:match("^(%w+)%.(%w+)$")
      local got, want = a and out[a][b] or out[slot], a and ref[bg][a][b] or ref[bg][slot]
      local d = lch.distance(got, want)
      assert(d < 0.02, ("%s %s: %s vs tokyonight %s (ΔE %.3f)"):format(bg, slot, got, want, d))
    end
  end
end)

test("text colors of every fixture palette reach the minimum contrast", function()
  local transfer = require("noctalia.transfer")
  local min = require("noctalia.config").defaults.min_contrast
  for name in vim.fs.dir(fixtures) do
    for _, bg in ipairs({ "dark", "light" }) do
      local out = transfer.palette(dofile(fixtures .. "/" .. name)[bg], bg, min)
      local slots = vim.list_extend(vim.deepcopy(transfer.accents), transfer.extras)
      for _, slot in ipairs(slots) do
        local a, b = slot:match("^(%w+)%.(%w+)$")
        local hex = a and out[a][b] or out[slot]
        for _, against in ipairs(transfer.background_extras[slot] and {} or { "bg", "bg_dark" }) do
          local c = lch.contrast(hex, out[against])
          assert(c >= min - 0.01, ("%s %s %s on %s: %.2f"):format(name, bg, slot, against, c))
        end
      end
    end
  end
end)

test("every highlight's text is readable on its own background", function()
  local groups = require("noctalia.groups")
  local min = require("noctalia.config").defaults.min_contrast
  for name in vim.fs.dir(fixtures) do
    for _, bg in ipairs({ "dark", "light" }) do
      noctalia.setup({ palette_path = fixtures .. "/" .. name, cache = false, follow_mode = false })
      local colors, opts = require("noctalia.colors").setup({ background = bg })
      local dim = {}
      for _, slot in ipairs(groups.dim_slots) do
        dim[type(colors[slot]) == "string" and colors[slot]:lower() or slot] = true
      end
      local hls = groups.setup(colors, opts)
      local checked = 0
      for group, hl in pairs(hls) do
        local fg, bg_ = type(hl.fg) == "string" and hl.fg:lower(), type(hl.bg) == "string" and hl.bg:lower()
        local line = vim.iter(groups.line_patterns):any(function(pattern)
          return group:find(pattern, 1, true) ~= nil
        end)
        if
          fg
          and bg_
          and fg:match("^#")
          and bg_:match("^#")
          and fg ~= bg_
          and not dim[fg]
          and not hl.link
          and not line
        then
          local c = lch.contrast(fg, bg_)
          assert(c >= min - 0.01, ("%s %s %s: %s on %s is %.2f"):format(name, bg, group, fg, bg_, c))
          checked = checked + 1
        end
      end
      assert(checked > 50, "only " .. checked .. " highlights checked")
    end
  end
  local nord = dofile(fixtures .. "/nord.lua")
  assert(nord.light, "nord fixture")
end)

test("every fixture palette loads in both modes", function()
  for name in vim.fs.dir(fixtures) do
    local data = dofile(fixtures .. "/" .. name)
    noctalia.setup({ palette_path = fixtures .. "/" .. name, cache = false, follow_mode = false })
    for _, bg in ipairs({ "dark", "light" }) do
      vim.o.background = bg
      vim.cmd.colorscheme("noctalia")
      eq(vim.g.colors_name, "noctalia", name .. " colors_name")
      eq(vim.o.background, bg, name .. " background")
      eq(normal_bg(), data[bg].surface, name .. " " .. bg .. " Normal bg")
      eq(vim.g.terminal_color_1, data[bg].terminal_normal_red, name .. " terminal red")
    end
  end
end)

test("follows Noctalia's mode, keeps a manual background until Noctalia switches", function()
  local path = tmp .. "/palette.lua"
  copy(fixtures .. "/tokyo-night.lua", path)
  local data = fixture("tokyo-night")
  noctalia.setup({ palette_path = path, cache = false })
  vim.o.background = "light"
  vim.cmd.colorscheme("default")
  vim.cmd.colorscheme("noctalia")
  eq(vim.o.background, "dark", "follows Noctalia on load")

  vim.o.background = "light" -- Neovim re-applies the colorscheme
  eq(vim.g.colors_name, "noctalia", "still active after :set bg")
  eq(vim.o.background, "light", "manual background kept")
  eq(normal_bg(), data.light.surface, "light palette applied")

  local loads = 0
  vim.api.nvim_create_autocmd("ColorScheme", {
    callback = function()
      loads = loads + 1
    end,
  })
  local function signal(content, what)
    require("noctalia.util").write(path, content)
    local before = loads
    vim.uv.kill(vim.uv.os_getpid(), "sigusr1")
    assert(
      vim.wait(3000, function()
        return loads > before
      end, 10),
      what .. ": no reload after SIGUSR1"
    )
  end

  local text = require("noctalia.util").read(path)
  signal(text:gsub('mode = "dark"', 'mode = "light"', 1), "Noctalia switches to light")
  eq(vim.o.background, "light", "light after Noctalia switch")
  signal(text, "Noctalia switches to dark")
  eq(vim.o.background, "dark", "dark after Noctalia switch")
  eq(normal_bg(), data.dark.surface, "dark palette applied")

  local catppuccin = fixture("catppuccin")
  signal(require("noctalia.util").read(fixtures .. "/catppuccin.lua"), "Noctalia changes palette")
  eq(normal_bg(), catppuccin.dark.surface, "new palette applied")

  vim.cmd.colorscheme("default")
  require("noctalia.util").write(path, text)
  vim.uv.kill(vim.uv.os_getpid(), "sigusr1")
  vim.wait(200)
  eq(vim.g.colors_name, "default", "signal ignored once another colorscheme is active")
end)

test("falls back to tokyonight's colors without a palette file", function()
  noctalia.setup({ palette_path = tmp .. "/missing.lua", cache = false, follow_mode = false })
  vim.o.background = "dark"
  vim.cmd.colorscheme("noctalia")
  eq(normal_bg(), require("noctalia.reference").dark.bg, "Normal bg")
end)

test("warns about an invalid palette file and falls back", function()
  local path = tmp .. "/invalid.lua"
  require("noctalia.util").write(path, 'return { mode = "dark", dark = {} }')
  local messages = {}
  local notify = vim.notify
  vim.notify = function(msg)
    table.insert(messages, msg)
  end
  noctalia.setup({ palette_path = path, cache = false, follow_mode = false })
  vim.o.background = "dark"
  local ok, err = pcall(vim.cmd.colorscheme, "noctalia")
  vim.notify = notify
  assert(ok, err)
  eq(normal_bg(), require("noctalia.reference").dark.bg, "Normal bg")
  assert(messages[1] and messages[1]:find("invalid dark.surface", 1, true), vim.inspect(messages))
end)

test("every group file loads and every plugin group is registered", function()
  local groups = require("noctalia.groups")
  local registered = {}
  for _, group in pairs(groups.plugins) do
    registered[group] = true
  end
  local core = { base = true, kinds = true, semantic_tokens = true, treesitter = true, init = true }
  local colors, opts = require("noctalia.colors").setup({ background = "dark" })
  local count = 0
  for name in vim.fs.dir(root .. "/lua/noctalia/groups") do
    local group = name:match("^(.+)%.lua$")
    if group and group ~= "init" then
      assert(type(groups.get(group, colors, opts)) == "table", group .. " returns no highlights")
      assert(core[group] or registered[group], group .. ".lua is not in M.plugins")
      count = count + 1
    end
  end
  assert(count > 60, "only " .. count .. " group files")
end)

test("lualine, barbecue and lightline themes build", function()
  noctalia.setup({ palette_path = fixtures .. "/gruvbox.lua", cache = false, follow_mode = false })
  vim.o.background = "dark"
  local colors = require("noctalia.colors").setup()
  eq(require("lualine.themes.noctalia").normal.a.bg, colors.blue, "lualine normal a")
  assert(require("barbecue.theme.noctalia").basename, "barbecue")
  assert(require("lightline.colorscheme.noctalia").normal, "lightline")
end)

test("install writes a hook-only user template and refuses to clobber", function()
  local path = tmp .. "/noctalia/neovim-palette.toml"
  local ok, msg = noctalia.install({ path = path })
  assert(ok, msg)
  local text = require("noctalia.util").read(path)
  assert(text:find("[theme.templates.user.neovim-palette]", 1, true), text)
  assert(text:find("post_hook = 'pkill -SIGUSR1 -x nvim || true'", 1, true), text)
  local cached = noctalia.noctalia_state_dir() .. "/community-templates/neovim-palette/palette.lua"
  assert(text:find("input_path = '" .. cached .. "'", 1, true), text)
  -- Without an output Noctalia renders nothing for the entry and runs its hook on every application.
  assert(not text:find("\noutput_path", 1, true), text)
  ok, msg = noctalia.install({ path = path })
  assert(ok and msg:find("up to date"), msg)
  require("noctalia.util").write(path, "# mine\n")
  ok = noctalia.install({ path = path })
  eq(ok, false, "overwrite without force")
  ok, msg = noctalia.install({ path = path, force = true })
  assert(ok, msg)
  ok, msg = noctalia.uninstall({ path = path })
  assert(ok and not vim.uv.fs_stat(path), msg)
end)

test("finds Noctalia's directories under NOCTALIA_*_HOME, then under the XDG ones", function()
  local config_home, state_home = vim.env.NOCTALIA_CONFIG_HOME, vim.env.NOCTALIA_STATE_HOME
  -- Like the XDG variables, these name a home root that holds a `noctalia` directory.
  vim.env.NOCTALIA_CONFIG_HOME = "/profile/config"
  vim.env.NOCTALIA_STATE_HOME = "/profile/state"
  local config_dir, state_dir = noctalia.noctalia_config_dir(), noctalia.noctalia_state_dir()
  vim.env.NOCTALIA_CONFIG_HOME, vim.env.NOCTALIA_STATE_HOME = nil, nil
  local xdg_config_dir, xdg_state_dir = noctalia.noctalia_config_dir(), noctalia.noctalia_state_dir()
  vim.env.NOCTALIA_CONFIG_HOME, vim.env.NOCTALIA_STATE_HOME = config_home, state_home

  eq(config_dir, "/profile/config/noctalia", "NOCTALIA_CONFIG_HOME")
  eq(state_dir, "/profile/state/noctalia", "NOCTALIA_STATE_HOME")
  eq(xdg_config_dir, vim.fs.normalize(vim.env.XDG_CONFIG_HOME .. "/noctalia"), "XDG_CONFIG_HOME")
  eq(xdg_state_dir, vim.fs.normalize(vim.env.XDG_STATE_HOME .. "/noctalia"), "XDG_STATE_HOME")
end)

test("detects the community template, from Settings or the config files", function()
  local Util = require("noctalia.util")
  local config_toml = noctalia.noctalia_config_dir() .. "/config.toml"
  local settings_toml = noctalia.noctalia_state_dir() .. "/settings.toml"
  Util.write(config_toml, "[theme.templates]\ncommunity_ids = [\n  'bat',\n  \"neovim-palette\",\n]\n")
  eq(vim.tbl_contains(noctalia.community_templates(), "neovim-palette"), true, "from config.toml")
  local ok, msg = noctalia.install({ path = tmp .. "/hook.toml" })
  assert(ok and vim.uv.fs_stat(tmp .. "/hook.toml"), msg)
  assert(not msg:find("enable", 1, true), msg)
  os.remove(tmp .. "/hook.toml")

  Util.write(settings_toml, '    [theme.templates]\n    community_ids = [ "lazyvim", "bat" ]\n')
  eq(vim.deep_equal(noctalia.community_templates(), { "lazyvim", "bat" }), true, "Settings override")
  os.remove(settings_toml)
  os.remove(config_toml)
  eq(#noctalia.community_templates(), 0, "none")
end)

test("install says to enable the community template when it is not enabled", function()
  local path = tmp .. "/hook.toml"
  local ok, msg = noctalia.install({ path = path })
  assert(ok and vim.uv.fs_stat(path), msg)
  assert(msg:find("enable the `neovim-palette` community template", 1, true), msg)
  os.remove(path)
end)

test("install writes neovim-palette.toml to Noctalia's config directory by default", function()
  local path = noctalia.noctalia_config_dir() .. "/neovim-palette.toml"
  local ok, msg = noctalia.install()
  assert(ok and vim.uv.fs_stat(path), msg)
  ok, msg = noctalia.uninstall()
  assert(ok and not vim.uv.fs_stat(path), msg)
end)

local function checkhealth()
  vim.cmd("checkhealth noctalia")
  local buf = vim.api.nvim_get_current_buf()
  vim.wait(3000, function()
    return vim.api.nvim_buf_line_count(buf) > 1
  end, 10)
  local text = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
  vim.cmd("bwipeout!")
  return text
end

test("checkhealth runs", function()
  noctalia.setup({ palette_path = fixtures .. "/tokyo-night.lua", cache = false })
  vim.cmd.colorscheme("noctalia")
  local text = checkhealth()
  assert(text:find("noctalia.nvim", 1, true), text)
  assert(not text:find("Failed to run healthcheck", 1, true), text)
end)

test("checkhealth reports live reload only with the install hook", function()
  local Util = require("noctalia.util")
  local config_toml = noctalia.noctalia_config_dir() .. "/config.toml"
  Util.write(config_toml, '[theme.templates]\ncommunity_ids = [ "neovim-palette" ]\n')
  local text = checkhealth()
  assert(text:find("no live reload", 1, true), text)

  local ok, msg = noctalia.install()
  assert(ok, msg)
  text = checkhealth()
  assert(not text:find("no live reload", 1, true), text)
  assert(text:find("live reload on SIGUSR1", 1, true) or text:find("`pkill` not found", 1, true), text)

  ok, msg = noctalia.uninstall()
  assert(ok, msg)
  os.remove(config_toml)
  text = checkhealth()
  assert(text:find("Noctalia does not render the palette", 1, true), text)
  assert(text:find("Enable `neovim-palette`", 1, true) and not text:find("templates.user", 1, true), text)
end)

test("checkhealth accepts a manual user template that renders templates/palette.lua", function()
  local manual = noctalia.noctalia_config_dir() .. "/manual.toml"
  require("noctalia.util").write(manual, table.concat({
    "[theme.templates.user.my-nvim]",
    ("input_path = '%s/templates/palette.lua'"):format(root),
    "output_path = '$XDG_STATE_HOME/nvim/noctalia/palette.lua'",
    "post_hook = 'pkill -SIGUSR1 -x nvim || true'",
  }, "\n") .. "\n")
  local text = checkhealth()
  os.remove(manual)
  assert(not text:find("Noctalia does not render the palette", 1, true), text)
  assert(text:find("manual.toml renders the palette", 1, true), text)
  assert(not text:find("no live reload", 1, true), text)
end)

local tokyonight = os.getenv("TOKYONIGHT")
if tokyonight and tokyonight ~= "" then
  test("matches tokyonight.nvim highlight for highlight on the Tokyo-Night palette", function()
    vim.opt.rtp:append(tokyonight)
    local function snapshot()
      return vim.api.nvim_get_hl(0, {})
    end
    for _, case in ipairs({ { "dark", "night", 0 }, { "light", "day", 2 } }) do
      local bg, style, allowed = case[1], case[2], case[3]
      vim.o.background = bg
      require("tokyonight").load({ style = style, cache = false })
      local want = snapshot()
      noctalia.setup({
        palette_path = fixtures .. "/tokyo-night.lua",
        cache = false,
        follow_mode = false,
        min_contrast = 0,
      })
      vim.o.background = bg
      vim.cmd.colorscheme("noctalia")
      local got = snapshot()
      local diffs = {}
      for name, w in pairs(want) do
        local g = got[name] or {}
        for _, attr in ipairs({ "fg", "bg", "sp" }) do
          if w[attr] ~= g[attr] then
            local d = (w[attr] and g[attr]) and lch.distance(hex(w[attr]), hex(g[attr])) or 1
            assert(d < 0.02, ("%s %s.%s: %s vs %s"):format(bg, name, attr, hex(g[attr]), hex(w[attr])))
            table.insert(diffs, name .. "." .. attr)
          end
        end
        local wl, gl = vim.deepcopy(w), vim.deepcopy(g)
        wl.fg, wl.bg, wl.sp, gl.fg, gl.bg, gl.sp = nil, nil, nil, nil, nil, nil
        assert(vim.deep_equal(wl, gl), ("%s %s: %s vs %s"):format(bg, name, vim.inspect(gl), vim.inspect(wl)))
      end
      assert(#diffs <= allowed, ("%s: %d colors differ: %s"):format(bg, #diffs, table.concat(diffs, ", ")))
    end
  end)
else
  print("skip matches tokyonight.nvim (set TOKYONIGHT=/path/to/tokyonight.nvim)")
end

print(("\n%d passed, %d failed"):format(passed, failed))
vim.fn.delete(tmp, "rf")
os.exit(failed == 0 and 0 or 1)
