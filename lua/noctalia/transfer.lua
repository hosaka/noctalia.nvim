-- Noctalia tokens -> tokyonight-shaped palette.
--
-- The highlight groups expect tokyonight's ~30 named colors; Noctalia gives a
-- surface, a foreground and 16 ANSI colors. Base slots are taken straight
-- from Noctalia, and every other slot is re-derived from tokyonight's own
-- reference palette (night for dark, day for light, see reference.lua):
--
--   * grays: their lightness position on the reference bg..fg ramp is
--     replayed on Noctalia's bg..fg ramp, keeping the reference tint ratio;
--   * extra hues (orange, teal, blue0..7, purple, red1, git.*): the six ANSI
--     accents define how each region of the hue wheel shifts in lightness,
--     chroma and hue between tokyonight and Noctalia, and every extra hue is
--     moved by the shift interpolated between its two neighbouring accents.
--
-- With Noctalia's Tokyo-Night palette this reproduces tokyonight itself; with
-- any other palette it keeps tokyonight's structure in that palette's colors.
local lch = require("noctalia.oklch")

local M = {}

M.accents = { "red", "yellow", "green", "cyan", "blue", "magenta" }

-- An accent whose hue moved further than this has no color of that hue in its
-- slot (Rosé Pine's "cyan" is pink): the warp keeps tokyonight's hue there.
M.max_hue_shift = 100

-- The normal ANSI color is used unless its contrast against the background is
-- off from tokyonight's by more than this ratio and the bright variant is
-- closer (Gruvbox's dim normal colors in dark mode).
M.contrast_tolerance = 1.25

-- Accents below this WCAG contrast against the background have their lightness
-- moved until they reach it. Only washed-out palettes hit it: Nord's and
-- Dracula's light palettes reuse their dark-mode colors. tokyonight day's
-- lowest accent (red) sits at 3.005.
M.min_contrast = 3

-- Includes fg_dark and terminal_black: ANSI white and bright black differ in
-- role between palettes (light Ayu's white is near its background), so they
-- are derived like the other grays rather than taken from the ANSI colors.
-- stylua: ignore
M.grays = {
  "bg_dark", "bg_dark1", "bg_highlight", "fg_gutter", "dark3", "comment", "dark5", "fg_dark", "terminal_black",
}

-- stylua: ignore
M.extras = {
  "blue0", "blue1", "blue2", "blue5", "blue6", "blue7", "teal", "green1", "green2",
  "purple", "magenta2", "orange", "red1", "git.add", "git.change", "git.delete",
}

local function get(t, key)
  local a, b = key:match("^(%w+)%.(%w+)$")
  if a then
    return t[a] and t[a][b]
  end
  return t[key]
end

local function set(t, key, value)
  local a, b = key:match("^(%w+)%.(%w+)$")
  if a then
    t[a] = t[a] or {}
    t[a][b] = value
  else
    t[key] = value
  end
end

local function lerp(a, b, t)
  return a + (b - a) * t
end

local function mix_lab(hex_a, hex_b, t)
  local a, b = lch.hex_to_oklab(hex_a), lch.hex_to_oklab(hex_b)
  local L, A, B = lerp(a[1], b[1], t), lerp(a[2], b[2], t), lerp(a[3], b[3], t)
  return { l = L, c = math.sqrt(A * A + B * B), h = math.deg(math.atan2(B, A)) % 360 }
end

local function pick_accent(tokens, name, ref)
  local target = lch.contrast(ref[name], ref.bg)
  local function off(hex)
    return math.abs(math.log(lch.contrast(hex, tokens.surface) / target))
  end
  local normal = tokens["terminal_normal_" .. name]
  local bright = tokens["terminal_bright_" .. name]
  if bright and off(normal) > math.log(M.contrast_tolerance) and off(bright) < off(normal) then
    return bright
  end
  return normal
end

local function ensure_contrast(hex, bg)
  if lch.contrast(hex, bg) >= M.min_contrast then
    return hex
  end
  -- Bisect lightness between the color (too close) and black or white (far enough).
  local c = lch.hex_to_oklch(hex)
  local lo, hi = c.l, lch.hex_to_oklch(bg).l > 0.5 and 0 or 1
  for _ = 1, 24 do
    local mid = (lo + hi) / 2
    if lch.contrast(lch.oklch_to_hex({ l = mid, c = c.c, h = c.h }), bg) < M.min_contrast then
      lo = mid
    else
      hi = mid
    end
  end
  return lch.oklch_to_hex({ l = hi, c = c.c, h = c.h })
end

local function transfer_gray(slot, ref, out)
  local d = lch.hex_to_oklch(get(ref, slot))
  local rbg, rfg = lch.hex_to_oklch(ref.bg), lch.hex_to_oklch(ref.fg)
  local t = (d.l - rbg.l) / (rfg.l - rbg.l)
  local rmix, nmix = mix_lab(ref.bg, ref.fg, t), mix_lab(out.bg, out.fg, t)
  local kc = rmix.c > 1e-4 and math.min(d.c / rmix.c, 4) or 1
  local dh = math.min(math.max(lch.hue_delta(rmix.h, d.h), -20), 20)
  return lch.oklch_to_hex({ l = nmix.l, c = nmix.c * kc, h = nmix.c > 0.01 and nmix.h + dh or d.h })
end

-- Per accent: how lightness, chroma and hue move from tokyonight to Noctalia.
local function build_warp(ref, out)
  local warp = {}
  for _, name in ipairs(M.accents) do
    local r, n = lch.hex_to_oklch(ref[name]), lch.hex_to_oklch(out[name])
    local dh = lch.hue_delta(r.h, n.h)
    warp[#warp + 1] = {
      h = r.h,
      dl = n.l - r.l,
      kc = r.c > 1e-4 and n.c / r.c or 1,
      dh = math.abs(dh) <= M.max_hue_shift and dh or 0,
    }
  end
  table.sort(warp, function(a, b)
    return a.h < b.h
  end)
  return warp
end

local function transfer_hue(slot, ref, warp)
  local d = lch.hex_to_oklch(get(ref, slot))
  -- The neighbouring accents (A before, B after) around d's hue.
  local A, B = warp[#warp], warp[1]
  for i = 1, #warp do
    local nxt = warp[i % #warp + 1]
    if lch.hue_delta(warp[i].h, d.h) >= 0 and lch.hue_delta(d.h, nxt.h) > 0 then
      A, B = warp[i], nxt
      break
    end
  end
  local span = (B.h - A.h) % 360
  local w = span > 0 and ((d.h - A.h) % 360) / span or 0
  return lch.oklch_to_hex({
    l = d.l + lerp(A.dl, B.dl, w),
    c = d.c * lerp(A.kc, B.kc, w),
    h = d.h + lerp(A.dh, B.dh, w),
  })
end

--- Builds a tokyonight-shaped palette from one mode's Noctalia tokens.
---@param tokens table<string, string> Noctalia tokens for a single mode
---@param background "dark"|"light"
---@return noctalia.Palette
function M.palette(tokens, background)
  local ref = require("noctalia.reference")[background]
  local out = {
    bg = tokens.surface,
    fg = tokens.on_surface,
    git = {},
  }
  for _, name in ipairs(M.accents) do
    out[name] = ensure_contrast(pick_accent(tokens, name, ref), out.bg)
  end
  for _, slot in ipairs(M.grays) do
    out[slot] = transfer_gray(slot, ref, out)
  end
  local warp = build_warp(ref, out)
  for _, slot in ipairs(M.extras) do
    set(out, slot, transfer_hue(slot, ref, warp))
  end
  return out
end

return M
