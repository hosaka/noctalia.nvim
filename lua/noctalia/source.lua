-- Reads the palette file Noctalia renders from templates/palette.lua.
local M = {}

local uv = vim.uv or vim.loop

-- Tokens the palette transfer needs in each mode.
M.required = { "surface", "on_surface", "terminal_normal_white", "terminal_bright_black" }
for _, name in ipairs({ "black", "red", "green", "yellow", "blue", "magenta", "cyan", "white" }) do
  table.insert(M.required, "terminal_normal_" .. name)
  table.insert(M.required, "terminal_bright_" .. name)
end

---@param opts? noctalia.Config
---@return string
function M.path(opts)
  local path = opts and opts.palette_path or (vim.fn.stdpath("state") .. "/noctalia/palette.lua")
  return vim.fs.normalize(path)
end

---@param data any
---@return boolean ok, string? err
function M.validate(data)
  if type(data) ~= "table" then
    return false, "palette file does not return a table"
  end
  if data.mode ~= "dark" and data.mode ~= "light" then
    return false, ("invalid mode %q"):format(tostring(data.mode))
  end
  for _, mode in ipairs({ "dark", "light" }) do
    if type(data[mode]) ~= "table" then
      return false, ("missing %s colors"):format(mode)
    end
    for _, token in ipairs(M.required) do
      local value = data[mode][token]
      if type(value) ~= "string" or not value:match("^#%x%x%x%x%x%x$") then
        return false, ("missing or invalid %s.%s"):format(mode, token)
      end
    end
  end
  return true
end

---@param path string
---@return noctalia.Data? data, string? err
function M.read(path)
  if not uv.fs_stat(path) then
    return nil, "missing"
  end
  -- The file is data only: run it without access to any globals.
  local chunk, err = loadfile(path, "t", {})
  if not chunk then
    return nil, err
  end
  local ok, data = pcall(chunk)
  if not ok then
    return nil, tostring(data)
  end
  local valid, verr = M.validate(data)
  if not valid then
    return nil, verr
  end
  for _, mode in ipairs({ "dark", "light" }) do
    for token, value in pairs(data[mode]) do
      data[mode][token] = value:lower()
    end
  end
  return data
end

local cache = {} ---@type {key: string, data: noctalia.Data?, err: string?}

--- Reads the palette file, re-reading it only when it changed on disk.
---@param opts? noctalia.Config
---@return noctalia.Data? data, string? err `"missing"` when there is no file yet
function M.load(opts)
  local path = M.path(opts)
  local stat = uv.fs_stat(path)
  local key = stat and ("%s:%d.%d:%d"):format(path, stat.mtime.sec, stat.mtime.nsec, stat.size) or path
  if cache.key ~= key then
    local data, err = M.read(path)
    cache = { key = key, data = data, err = err }
  end
  return cache.data, cache.err
end

return M
