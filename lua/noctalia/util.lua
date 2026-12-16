-- Modified from tokyonight.nvim (lua/tokyonight/util.lua), Apache-2.0; see NOTICE.
local M = {}

M.bg = "#000000"
M.fg = "#ffffff"

local uv = vim.uv or vim.loop

---@param c  string
local function rgb(c)
  c = string.lower(c)
  return { tonumber(c:sub(2, 3), 16), tonumber(c:sub(4, 5), 16), tonumber(c:sub(6, 7), 16) }
end

local me = debug.getinfo(1, "S").source:sub(2)
me = vim.fn.fnamemodify(me, ":h:h")

--- Root directory of the plugin.
M.root = vim.fn.fnamemodify(me, ":h")

function M.mod(modname)
  if package.loaded[modname] then
    return package.loaded[modname]
  end
  local ret = loadfile(me .. "/" .. modname:gsub("%.", "/") .. ".lua")()
  package.loaded[modname] = ret
  return ret
end

---@param foreground string foreground color
---@param background string background color
---@param alpha number|string number between 0 and 1. 0 results in bg, 1 results in fg
function M.blend(foreground, alpha, background)
  alpha = type(alpha) == "string" and (tonumber(alpha, 16) / 0xff) or alpha
  local bg = rgb(background)
  local fg = rgb(foreground)

  local blendChannel = function(i)
    local ret = (alpha * fg[i] + ((1 - alpha) * bg[i]))
    return math.floor(math.min(math.max(0, ret), 255) + 0.5)
  end

  return string.format("#%02x%02x%02x", blendChannel(1), blendChannel(2), blendChannel(3))
end

function M.blend_bg(hex, amount, bg)
  return M.blend(hex, amount, bg or M.bg)
end
M.darken = M.blend_bg

function M.blend_fg(hex, amount, fg)
  return M.blend(hex, amount, fg or M.fg)
end
M.lighten = M.blend_fg

---@param groups noctalia.Highlights
---@return table<string, vim.api.keyset.highlight>
function M.resolve(groups)
  for _, hl in pairs(groups) do
    if type(hl.style) == "table" then
      for k, v in pairs(hl.style) do
        hl[k] = v
      end
      hl.style = nil
    end
  end
  return groups
end

---@param file string
function M.read(file)
  local fd = assert(io.open(file, "r"))
  ---@type string
  local data = fd:read("*a")
  fd:close()
  return data
end

---@param file string
---@param contents string
function M.write(file, contents)
  vim.fn.mkdir(vim.fn.fnamemodify(file, ":h"), "p")
  local fd = assert(io.open(file, "w+"))
  fd:write(contents)
  fd:close()
end

--- Changes whenever a group file is added, removed or edited, so the cache
--- never serves highlights from older group definitions.
---@return string
function M.groups_fingerprint()
  if not M._fingerprint then
    local dir, parts = me .. "/noctalia/groups", {}
    for name in vim.fs.dir(dir) do
      local stat = uv.fs_stat(dir .. "/" .. name)
      if stat then
        parts[#parts + 1] = ("%s:%d:%d"):format(name, stat.mtime.sec, stat.size)
      end
    end
    table.sort(parts)
    M._fingerprint = vim.fn.sha256(table.concat(parts, ","))
  end
  return M._fingerprint
end

M.cache = {}

function M.cache.file(key)
  return vim.fn.stdpath("cache") .. "/noctalia-" .. key .. ".json"
end

---@param key string
function M.cache.read(key)
  ---@type boolean, noctalia.Cache
  local ok, ret = pcall(function()
    return vim.json.decode(M.read(M.cache.file(key)), { luanil = {
      object = true,
      array = true,
    } })
  end)
  return ok and ret or nil
end

---@param key string
---@param data noctalia.Cache
function M.cache.write(key, data)
  pcall(M.write, M.cache.file(key), vim.json.encode(data))
end

function M.cache.clear()
  for _, key in ipairs({ "dark", "light" }) do
    uv.fs_unlink(M.cache.file(key))
  end
end

return M
