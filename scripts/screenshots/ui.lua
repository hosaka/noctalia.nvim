-- Renders what an embedded Neovim shows to HTML, through the UI protocol.
--   nvim --clean --headless -l ui.lua <scene.lua> <out.html> <cwd> <cols> <rows> <json-args>
-- The scene runs in the child after the UI attaches, with the decoded JSON args as `...`;
-- `args.keys` are then typed one entry at a time, and `args.font` names the font.
-- Used by scripts/screenshots.sh.
local scene, out, cwd = arg[1], arg[2], arg[3]
local cols, rows = tonumber(arg[4]), tonumber(arg[5])
local args = vim.json.decode(arg[6] or "{}")
local uv = vim.uv

local stdin, stdout = uv.new_pipe(), uv.new_pipe()
local child = uv.spawn("nvim", {
  args = { "--embed", "--clean", "-n", "-i", "NONE" },
  stdio = { stdin, stdout, nil },
  cwd = cwd,
}, function() end)
assert(child, "failed to start nvim")

local grid, hl, default = {}, { [0] = {} }, { fg = 0xc0caf5, bg = 0x1a1b26, sp = 0xff0000 }
local cursor = { 0, 0 }
local responses, msgid, last_event = {}, 0, uv.hrtime()

local handlers = {}
function handlers.grid_resize(_, w, h)
  for r = 0, h - 1 do
    grid[r] = grid[r] or {}
    for c = 0, w - 1 do
      grid[r][c] = grid[r][c] or { " ", 0 }
    end
  end
end
function handlers.grid_clear()
  for r = 0, rows - 1 do
    for c = 0, cols - 1 do
      grid[r][c] = { " ", 0 }
    end
  end
end
function handlers.default_colors_set(fg, bg, sp)
  default = { fg = fg, bg = bg, sp = sp }
end
function handlers.hl_attr_define(id, attr)
  hl[id] = attr
end
function handlers.grid_cursor_goto(_, row, col)
  cursor = { row, col }
end
function handlers.grid_line(_, row, col, cells)
  local id = 0
  for _, cell in ipairs(cells) do
    id = cell[2] or id
    for _ = 1, cell[3] or 1 do
      grid[row][col] = { cell[1], id }
      col = col + 1
    end
  end
end
function handlers.grid_scroll(_, top, bot, left, right, n)
  local from, to, step = top, bot - 1 - n, 1
  if n < 0 then
    from, to, step = bot - 1, top - n, -1
  end
  for r = from, to, step do
    for c = left, right - 1 do
      grid[r][c] = grid[r + n][c]
    end
  end
end

local decode = vim.mpack.Unpacker()
local unpack_args = _G.unpack or table.unpack
stdout:read_start(function(err, chunk)
  assert(not err, err)
  if not chunk then
    return
  end
  local pos = 1
  while pos <= #chunk do
    local msg
    msg, pos = decode(chunk, pos)
    if msg == nil then
      break
    end
    if msg[1] == 1 then
      responses[msg[2]] = { msg[3], msg[4] }
    elseif msg[1] == 2 and msg[2] == "redraw" then
      for _, batch in ipairs(msg[3]) do
        local fn = handlers[batch[1]]
        if fn then
          for i = 2, #batch do
            fn(unpack_args(batch[i]))
          end
        end
      end
      last_event = uv.hrtime()
    end
  end
end)

local function request(method, params)
  msgid = msgid + 1
  local id = msgid
  stdin:write(vim.mpack.encode({ 0, id, method, params }))
  assert(
    vim.wait(20000, function()
      return responses[id] ~= nil
    end, 5),
    "timeout: " .. method
  )
  local res = responses[id]
  if res[1] ~= vim.NIL then
    error(method .. ": " .. vim.inspect(res[1]))
  end
  return res[2]
end

local function settle(ms)
  vim.wait(30000, function()
    return (uv.hrtime() - last_event) / 1e6 > ms
  end, 20)
end

request("nvim_ui_attach", { cols, rows, { rgb = true, ext_linegrid = true } })
request("nvim_exec_lua", { "local f = assert(loadfile((...))); f(select(2, ...))", { scene, args } })
settle(800)
for _, keys in ipairs(args.keys or {}) do
  request("nvim_input", { keys })
  settle(400)
end
settle(800)
local messages = request("nvim_exec2", { "messages", { output = true } }).output
if messages ~= "" then
  io.stderr:write("messages: " .. messages .. "\n")
end

local function color(n)
  return ("#%06x"):format(n)
end
local function esc(s)
  return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local html = {}
for r = 0, rows - 1 do
  local line = {}
  for c = 0, cols - 1 do
    local cell = grid[r][c]
    if cell[1] ~= "" then
      local a = hl[cell[2]] or {}
      local fg, bg, sp = a.foreground or default.fg, a.background or default.bg, a.special or default.sp
      if a.reverse then
        fg, bg = bg, fg
      end
      if r == cursor[1] and c == cursor[2] and args.cursor ~= false then
        fg, bg = bg, fg
      end
      local wide = c + 1 < cols and grid[r][c + 1][1] == ""
      local style = { ("color:%s;background:%s"):format(color(fg), color(bg)) }
      if wide then
        style[#style + 1] = "width:2ch"
      end
      if a.bold then
        style[#style + 1] = "font-weight:bold"
      end
      if a.italic then
        style[#style + 1] = "font-style:italic"
      end
      if a.strikethrough then
        style[#style + 1] = "text-decoration:line-through"
      end
      local deco = a.undercurl and "wavy"
        or a.underdashed and "dashed"
        or a.underdotted and "dotted"
        or a.underdouble and "double"
        or (a.underline and "solid")
      if deco then
        style[#style + 1] = ("text-decoration:underline %s %s;text-underline-offset:6px"):format(deco, color(sp))
      end
      line[#line + 1] = ('<i style="%s">%s</i>'):format(table.concat(style, ";"), esc(cell[1]))
    end
  end
  html[#html + 1] = "<div>" .. table.concat(line) .. "</div>"
end

local page = ([[<!DOCTYPE html>
<html><head><meta charset="utf-8"><style>
html, body { margin: 0; background: #ff00ff; }
#screen { display: inline-block; vertical-align: top; overflow: hidden; padding: 0; background: %s; }
#screen div { height: 1.3em; white-space: pre; }
#screen i { display: inline-block; width: 1ch; height: 1.3em; line-height: 1.3em; font-style: normal;
  overflow: visible; vertical-align: top; }
body { font: 30px/1.3 "%s", monospace; font-variant-ligatures: none; }
</style></head><body><div id="screen">%s</div></body></html>
]]):format(color(default.bg), args.font or "monospace", table.concat(html, "\n"))
local f = assert(io.open(out, "w"))
f:write(page)
f:close()
pcall(request, "nvim_command", { "qa!" })
child:kill("sigterm")
