#!/usr/bin/env bash
# Runs the headless test suite in a throwaway XDG environment.
#
#   tests/run.sh
#   TOKYONIGHT=path/to/tokyonight.nvim tests/run.sh   # also compare with tokyonight
#
# The fixtures in tests/fixtures were rendered by `noctalia theme --theme-json
# <palette.json> -r templates/palette.lua:<fixture>` from Noctalia's built-in
# palettes, plus one wallpaper palette rendered with `--terminal-colors standard`.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

export XDG_CONFIG_HOME=$tmp/config XDG_STATE_HOME=$tmp/state XDG_CACHE_HOME=$tmp/cache XDG_DATA_HOME=$tmp/data
export NOCTALIA_CONFIG_HOME=$tmp/noctalia

nvim --clean --headless -l "$root/tests/spec.lua"
