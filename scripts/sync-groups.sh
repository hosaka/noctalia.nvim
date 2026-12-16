#!/usr/bin/env bash
# Syncs highlight groups from tokyonight.nvim into lua/noctalia/groups.
#
#   scripts/sync-groups.sh [path/to/tokyonight.nvim]
#
# Without a path, the latest tokyonight.nvim is cloned into a temporary
# directory. Every upstream group file except init.lua is copied with
# `tokyonight` renamed to `noctalia`; local edits to those files are
# overwritten, so review the result with `git diff`. Plugin map entries that
# upstream's groups/init.lua has and ours lacks are listed, to be added by hand.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
src=${1:-}
if [ -z "$src" ]; then
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  git clone --quiet --depth 1 https://github.com/folke/tokyonight.nvim "$tmp/tokyonight.nvim"
  src=$tmp/tokyonight.nvim
fi

upstream=$src/lua/tokyonight/groups
ours=$root/lua/noctalia/groups
[ -d "$upstream" ] || { echo "not a tokyonight.nvim checkout: $src" >&2; exit 1; }

count=0
for file in "$upstream"/*.lua; do
  name=$(basename "$file")
  [ "$name" = init.lua ] && continue
  {
    echo "-- Copied from tokyonight.nvim (lua/tokyonight/groups/$name) with \`tokyonight\` renamed"
    echo "-- to \`noctalia\`, Apache-2.0; see NOTICE. Overwritten by scripts/sync-groups.sh."
    sed 's/tokyonight/noctalia/g' "$file"
  } >"$ours/$name"
  count=$((count + 1))
done

commit=$(git -C "$src" rev-parse HEAD)
echo "$commit" >"$ours/UPSTREAM"
echo "synced $count group files from tokyonight.nvim ${commit:0:7}"

missing=0
while IFS= read -r entry; do
  key=$(sed -E 's/^\s*\["([^"]+)"\].*/\1/' <<<"$entry")
  if ! grep -qF "[\"$key\"]" "$ours/init.lua"; then
    [ "$missing" = 0 ] && echo "add to M.plugins in lua/noctalia/groups/init.lua:"
    echo "  $entry"
    missing=$((missing + 1))
  fi
done < <(grep -E '^\s*\["[^"]+"\]\s*=\s*"[^"]+"' "$upstream/init.lua")
