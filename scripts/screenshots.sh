#!/usr/bin/env bash
# Renders the README screenshots into screenshots/ (git-ignored), one per palette
# and mode. Upload them to a GitHub issue and use the attachment URLs in README.md.
#
#   FONT="JetBrainsMono Nerd Font" scripts/screenshots.sh [path/to/mini.nvim] [palette...]
#
# RTP_APPEND, a colon-separated list of directories appended to 'runtimepath',
# supplies the bash parser and its queries for README.md's ```sh blocks, as
# nvim-treesitter installs them:
#   RTP_APPEND=~/.local/share/nvim/site:path/to/nvim-treesitter/runtime
#
# Palettes are fixtures in tests/fixtures (default: those in the README). An
# embedded Neovim shows scripts/screenshots/scene.lua; its screen is drawn to
# HTML with the real highlight colors and captured by headless Firefox.
# Needs firefox and ImageMagick, and a Nerd Font for icons. Without a path,
# mini.nvim is cloned into a temporary directory.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
here=$root/scripts/screenshots
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

mini=${1:-}
[ $# -gt 0 ] && shift
if [ -z "$mini" ]; then
  git clone --quiet --depth 1 https://github.com/echasnovski/mini.nvim "$tmp/mini.nvim"
  mini=$tmp/mini.nvim
fi
palettes=("$@")
[ ${#palettes[@]} -gt 0 ] || palettes=(noctalia tokyo-night catppuccin gruvbox kanagawa nord)

extra=""
IFS=: read -ra dirs <<<"${RTP_APPEND:-}"
for dir in "${dirs[@]}"; do
  [ -n "$dir" ] && extra+="${extra:+,}\"$dir\""
done

mkdir -p "$root/screenshots" "$tmp/firefox"
for name in "${palettes[@]}"; do
  for mode in dark light; do
    args=$(printf '{"plugin":"%s","mini":"%s","palette":"%s","background":"%s","font":"%s","rtp_append":[%s],"keys":["A<F2>"]}' \
      "$root" "$mini" "$root/tests/fixtures/$name.lua" "$mode" "${FONT:-monospace}" "$extra")
    nvim --clean --headless -l "$here/ui.lua" "$here/scene.lua" "$tmp/screen.html" "$root" 160 40 "$args"
    firefox --headless --no-remote --profile "$tmp/firefox" --screenshot "$tmp/screen.png" \
      --window-size=3200,2000 "file://$tmp/screen.html" >/dev/null 2>&1
    # The page background is magenta: trim it away, keeping Neovim's screen.
    magick "$tmp/screen.png" -trim +repage -resize 2048x "$root/screenshots/$name-$mode.png"
    echo "screenshots/$name-$mode.png"
  done
done
