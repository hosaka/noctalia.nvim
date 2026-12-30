local config = require("noctalia.config")

local M = {}

M.name = "noctalia"

-- Noctalia's mode as of the last load. While it stays the same, 'background'
-- is left to the user; when Noctalia switches, 'background' follows.
local last_mode ---@type string?
local warned ---@type string?

---@param opts? noctalia.Config
function M.setup(opts)
  config.setup(opts)
  M.commands()
end

--- Applies the colorscheme. Called by `:colorscheme noctalia`.
---@param opts? noctalia.Config
function M.load(opts)
  opts = config.extend(opts)

  -- Coming from another colorscheme: follow Noctalia's mode again.
  if vim.g.colors_name ~= M.name then
    last_mode = nil
  end

  local data, err = require("noctalia.source").load(opts)
  if err and err ~= "missing" and warned ~= err then
    warned = err
    vim.notify(("noctalia: ignoring %s: %s"):format(require("noctalia.source").path(opts), err), vim.log.levels.WARN)
  end

  if opts.follow_mode and data and data.mode ~= last_mode then
    last_mode = data.mode
    if vim.o.background ~= data.mode then
      -- Don't let the 'background' change reload a colorscheme on its own.
      vim.g.colors_name = nil
      vim.o.background = data.mode
    end
  end

  M.autocmds(opts)
  M.commands()
  return require("noctalia.theme").setup(opts)
end

--- Re-applies the colorscheme if it is active, picking up palette changes.
function M.reload()
  if vim.g.colors_name == M.name then
    vim.cmd.colorscheme(M.name)
  end
end

---@param opts noctalia.Config
function M.autocmds(opts)
  local group = vim.api.nvim_create_augroup("noctalia", { clear = true })
  if opts.live_reload then
    vim.api.nvim_create_autocmd("Signal", {
      group = group,
      pattern = "SIGUSR1",
      desc = "Reload the noctalia colorscheme after Noctalia rewrites its palette",
      callback = function()
        vim.schedule(M.reload)
      end,
    })
  end
end

local function xdg_dir(var, fallback)
  local dir = os.getenv(var)
  return (dir and dir ~= "") and dir or vim.fn.expand(fallback)
end

--- Noctalia's own directory of one kind ("CONFIG" or "STATE"). `NOCTALIA_<kind>_HOME` wins
--- over `XDG_<kind>_HOME`; both name a home root that holds a `noctalia` directory.
local function noctalia_dir(kind, fallback)
  local home = os.getenv("NOCTALIA_" .. kind .. "_HOME")
  if not home or home == "" then
    home = xdg_dir("XDG_" .. kind .. "_HOME", fallback)
  end
  return vim.fs.normalize(home .. "/noctalia")
end

--- Noctalia's config directory.
function M.noctalia_config_dir()
  return noctalia_dir("CONFIG", "~/.config")
end

--- Id of the Noctalia community template that renders the palette.
M.community_id = "neovim-palette"

--- Noctalia's state directory, holding the Settings window's choices and the community template cache.
function M.noctalia_state_dir()
  return noctalia_dir("STATE", "~/.local/state")
end

--- Where the community template writes the palette.
function M.community_palette_path()
  return vim.fs.normalize(xdg_dir("XDG_STATE_HOME", "~/.local/state") .. "/nvim/noctalia/palette.lua")
end

--- Ids of the community templates enabled in Noctalia. A selection made in the Settings window
--- (state/settings.toml) replaces the one in the config files.
---@return string[]
function M.community_templates()
  local Util = require("noctalia.util")
  local function ids(path)
    local ok, text = pcall(Util.read, path)
    local list = ok and text:match("community_ids%s*=%s*(%b[])")
    if not list then
      return
    end
    local out = {}
    for _, id in list:gmatch("([\"'])(.-)%1") do
      out[#out + 1] = id
    end
    return out
  end
  local selected = ids(M.noctalia_state_dir() .. "/settings.toml")
  if selected then
    return selected
  end
  selected = {}
  local dir = M.noctalia_config_dir()
  if (vim.uv or vim.loop).fs_stat(dir) then
    for name, kind in vim.fs.dir(dir) do
      if kind == "file" and name:match("%.toml$") then
        vim.list_extend(selected, ids(dir .. "/" .. name) or {})
      end
    end
  end
  return selected
end

--- Id of the Noctalia user template that `install` writes. It matches the community template's
--- id: Noctalia keeps user and community templates apart, so the two do not collide.
M.user_id = M.community_id

--- The file `install` writes, in Noctalia's config directory.
function M.install_path()
  return M.noctalia_config_dir() .. "/" .. M.user_id .. ".toml"
end

--- The Noctalia user template that signals Neovim, as TOML. The community template renders the
--- palette; this entry has no output, so Noctalia renders nothing for it and runs its hook on
--- every template application. Noctalia processes user templates after community templates, so
--- the palette is written before the signal is sent.
function M.template_toml()
  local lines = {
    "# Written by noctalia.nvim (:Noctalia install).",
    ("# Noctalia renders the Neovim palette with the `%s` community template."):format(M.community_id),
    "# This entry then signals running Neovim instances to reload it. It has no",
    "# output_path, so it renders nothing: input_path is there because Noctalia",
    "# ignores an entry without one.",
    ("[theme.templates.user.%s]"):format(M.user_id),
    ("input_path = '%s/community-templates/%s/palette.lua'"):format(M.noctalia_state_dir(), M.community_id),
    "post_hook = 'pkill -SIGUSR1 -x nvim || true'",
  }
  return table.concat(lines, "\n") .. "\n"
end

--- Sets up live reload by writing a TOML file with the hook-only user template
--- to Noctalia's config directory, which Noctalia picks up on its own.
---@param opts? {path?: string, force?: boolean}
---@return boolean ok, string message
function M.install(opts)
  opts = opts or {}
  local path = opts.path or M.install_path()
  local content = M.template_toml()
  local Util = require("noctalia.util")
  local ok, current = pcall(Util.read, path)
  if ok and current == content then
    return true, path .. " is already up to date"
  end
  if ok and not opts.force then
    return false, path .. " exists with other content; use :Noctalia install! to overwrite it"
  end
  local written, err = pcall(Util.write, path, content)
  if not written then
    return false, tostring(err)
  end
  local msg = "wrote " .. path .. "; Noctalia will signal Neovim after it renders the palette"
  if not vim.tbl_contains(M.community_templates(), M.community_id) then
    msg = ("%s. Now enable the `%s` community template in Noctalia Settings -> Templates"):format(msg, M.community_id)
  end
  return true, msg
end

--- Removes the TOML file written by `install`.
---@param opts? {path?: string}
---@return boolean ok, string message
function M.uninstall(opts)
  local path = (opts and opts.path) or M.install_path()
  if not (vim.uv or vim.loop).fs_stat(path) then
    return true, path .. " does not exist"
  end
  local ok, err = os.remove(path)
  return ok ~= nil, ok and ("removed " .. path) or tostring(err)
end

function M.commands()
  vim.api.nvim_create_user_command("Noctalia", function(cmd)
    local sub = cmd.fargs[1]
    local ok, msg
    if sub == "install" then
      ok, msg = M.install({ force = cmd.bang })
    elseif sub == "uninstall" then
      ok, msg = M.uninstall()
    elseif sub == "reload" then
      vim.cmd.colorscheme(M.name)
      return
    else
      vim.notify("noctalia: usage: Noctalia install[!] | uninstall | reload", vim.log.levels.ERROR)
      return
    end
    vim.notify("noctalia: " .. msg, ok and vim.log.levels.INFO or vim.log.levels.ERROR)
  end, {
    nargs = 1,
    bang = true,
    desc = "noctalia.nvim: install or uninstall the live reload hook, or reload",
    complete = function()
      return { "install", "uninstall", "reload" }
    end,
  })
end

return M
