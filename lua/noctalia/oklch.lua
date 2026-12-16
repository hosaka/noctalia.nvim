-- sRGB <-> OKLab/OKLCH helpers (Björn Ottosson's matrices) and WCAG contrast.
local M = {}

local function to_linear(c)
  c = c / 255
  return c <= 0.04045 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4
end

local function from_linear(c)
  c = c <= 0.0031308 and 12.92 * c or 1.055 * c ^ (1 / 2.4) - 0.055
  return c * 255
end

local function cbrt(x)
  return x < 0 and -((-x) ^ (1 / 3)) or x ^ (1 / 3)
end

function M.hex_to_oklab(hex)
  local r = to_linear(tonumber(hex:sub(2, 3), 16))
  local g = to_linear(tonumber(hex:sub(4, 5), 16))
  local b = to_linear(tonumber(hex:sub(6, 7), 16))
  local l = cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
  local m = cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
  local s = cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
  return {
    0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
    1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
    0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
  }
end

-- Returns linear r, g, b (may be out of [0, 1] when out of gamut).
local function oklab_to_linear(L, a, b)
  local l = (L + 0.3963377774 * a + 0.2158037573 * b) ^ 3
  local m = (L - 0.1055613458 * a - 0.0638541728 * b) ^ 3
  local s = (L - 0.0894841775 * a - 1.2914855480 * b) ^ 3
  return 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
    -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
    -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s
end

function M.hex_to_oklch(hex)
  local lab = M.hex_to_oklab(hex)
  local h = math.deg(math.atan2(lab[3], lab[2])) % 360
  return { l = lab[1], c = math.sqrt(lab[2] ^ 2 + lab[3] ^ 2), h = h }
end

-- Converts OKLCH to hex, reducing chroma until the color fits in sRGB.
function M.oklch_to_hex(lch)
  local L = math.min(math.max(lch.l, 0), 1)
  local c, hr = math.max(lch.c, 0), math.rad(lch.h)
  local r, g, b
  for _ = 1, 24 do
    r, g, b = oklab_to_linear(L, c * math.cos(hr), c * math.sin(hr))
    local eps = 1e-4
    if r >= -eps and r <= 1 + eps and g >= -eps and g <= 1 + eps and b >= -eps and b <= 1 + eps then
      break
    end
    c = c * 0.92
  end
  local function ch(x)
    return math.floor(math.min(math.max(from_linear(math.min(math.max(x, 0), 1)), 0), 255) + 0.5)
  end
  return string.format("#%02x%02x%02x", ch(r), ch(g), ch(b))
end

-- Signed shortest angular distance from a to b, in degrees.
function M.hue_delta(a, b)
  return (b - a + 180) % 360 - 180
end

function M.distance(hex_a, hex_b)
  local a, b = M.hex_to_oklab(hex_a), M.hex_to_oklab(hex_b)
  return math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2)
end

-- WCAG 2.x contrast ratio between two hex colors.
function M.contrast(hex_a, hex_b)
  local function lum(hex)
    local r = to_linear(tonumber(hex:sub(2, 3), 16))
    local g = to_linear(tonumber(hex:sub(4, 5), 16))
    local b = to_linear(tonumber(hex:sub(6, 7), 16))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b
  end
  local a, b = lum(hex_a), lum(hex_b)
  return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05)
end

--- The color with its lightness moved, away from the backgrounds, until it has at least
--- `min` WCAG contrast against every one of them; unchanged when it already does. Hue and
--- chroma are kept (chroma only shrinks to stay in gamut).
---@param hex string
---@param bgs string[] backgrounds, all lighter or all darker than the color should end up
---@param min number
function M.ensure_contrast(hex, bgs, min)
  local function enough(h)
    for _, bg in ipairs(bgs) do
      if M.contrast(h, bg) < min then
        return false
      end
    end
    return true
  end
  if enough(hex) then
    return hex
  end
  -- Bisect lightness between the color (too close) and black or white (far enough).
  local c = M.hex_to_oklch(hex)
  local lo, hi = c.l, M.hex_to_oklch(bgs[1]).l > 0.5 and 0 or 1
  for _ = 1, 24 do
    local mid = (lo + hi) / 2
    if enough(M.oklch_to_hex({ l = mid, c = c.c, h = c.h })) then
      hi = mid
    else
      lo = mid
    end
  end
  return M.oklch_to_hex({ l = hi, c = c.c, h = c.h })
end

return M
