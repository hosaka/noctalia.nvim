#!/usr/bin/env bash
# Syncs highlight groups from tokyonight.nvim into lua/noctalia/groups.
#
#   scripts/sync-groups.sh [path/to/tokyonight.nvim]
#
# Without a path, the latest tokyonight.nvim is cloned into a temporary
# directory. Every upstream group file except init.lua is copied with
# `tokyonight` renamed to `noctalia`; local edits to those files are
# overwritten, so review the result with `git diff`. Plugin map entries that
# upstream's groups/init.lua has and ours lacks are added to M.plugins.
#
# The report, in Markdown, lists what still needs a human: group files upstream
# removed, and upstream changes since the last sync to the files ported by hand
# (colors, config, theme, util, groups/init.lua, statusline themes). The weekly
# .forgejo/workflows/sync-groups.yml job puts it in its pull request; under
# Actions, the number of hand-ported files to review is written to
# $GITHUB_OUTPUT as `to_port`.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
src=${1:-}
if [ -z "$src" ]; then
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  # Full history (without blobs) so the hand-ported files can be compared with the last sync.
  git clone --quiet --filter=blob:none https://github.com/folke/tokyonight.nvim "$tmp/tokyonight.nvim"
  src=$tmp/tokyonight.nvim
fi

upstream=$src/lua/tokyonight/groups
ours=$root/lua/noctalia/groups
[ -d "$upstream" ] || { echo "not a tokyonight.nvim checkout: $src" >&2; exit 1; }

previous=$(cat "$ours/UPSTREAM" 2>/dev/null || true)
commit=$(git -C "$src" rev-parse HEAD)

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
echo "$commit" >"$ours/UPSTREAM"
echo "Synced $count group files from tokyonight.nvim ${commit:0:7}."
if [ -n "$previous" ] && [ "$previous" != "$commit" ]; then
  echo "Upstream changes since the last sync: https://github.com/folke/tokyonight.nvim/compare/$previous...$commit"
fi

# Upstream plugin map entries we lack, inserted into M.plugins in sorted order,
# as upstream keeps them.
missing=()
while IFS= read -r entry; do
  key=$(sed -E 's/^\s*\["([^"]+)"\].*/\1/' <<<"$entry")
  grep -qF "[\"$key\"]" "$ours/init.lua" || missing+=("$(sed -E 's/,?\s*$/,/' <<<"$entry")")
done < <(grep -E '^\s*\["[^"]+"\]\s*=\s*"[^"]+"' "$upstream/init.lua")
if [ ${#missing[@]} -gt 0 ]; then
  LC_ALL=C awk -v entries="$(printf '%s\n' "${missing[@]}" | LC_ALL=C sort)" '
    function key(line) { return match(line, /\["[^"]+"\]/) ? substr(line, RSTART + 2, RLENGTH - 4) : "" }
    BEGIN { n = split(entries, add, "\n"); i = 1 }
    /^M\.plugins = \{/ { inside = 1; print; next }
    inside && /^\}/ {
      if (i <= n && held != "" && held !~ /,[[:space:]]*$/) held = held ","
      if (held != "") print held
      while (i <= n) print add[i++]
      inside = 0; held = ""; print; next
    }
    inside {
      if (held != "") print held
      k = key($0)
      while (k != "" && i <= n && key(add[i]) < k) print add[i++]
      held = $0; next
    }
    { print }
  ' "$ours/init.lua" >"$ours/init.lua.new"
  mv "$ours/init.lua.new" "$ours/init.lua"
  echo
  echo "Added to M.plugins in lua/noctalia/groups/init.lua:"
  re='\["([^"]+)"\][[:space:]]*=[[:space:]]*"([^"]+)"'
  for entry in "${missing[@]}"; do
    [[ $entry =~ $re ]] && printf -- "- \`%s\` (group \`%s\`)\n" "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}"
  done
fi

# Group files upstream no longer has: kept, but worth a look.
removed=()
for file in "$ours"/*.lua; do
  name=$(basename "$file")
  [ "$name" = init.lua ] || [ -f "$upstream/$name" ] || removed+=("$name")
done
if [ ${#removed[@]} -gt 0 ]; then
  echo
  echo "No longer in tokyonight.nvim (kept here, remove by hand if unused):"
  printf -- "- \`lua/noctalia/groups/%s\`\n" "${removed[@]}"
fi

# Upstream changes to files ported by hand since the last sync, ignoring release
# version bumps.
ported=(
  lua/tokyonight/colors lua/tokyonight/config.lua lua/tokyonight/theme.lua lua/tokyonight/util.lua
  lua/tokyonight/groups/init.lua lua/lualine/themes/_tokyonight.lua lua/barbecue/theme/tokyonight.lua
  lua/lightline/colorscheme/tokyonight.lua autoload/lightline/colorscheme/tokyonight.vim
)
to_port=()
if [ -n "$previous" ] && [ "$previous" != "$commit" ]; then
  if git -C "$src" cat-file -e "$previous^{commit}" 2>/dev/null; then
    mapfile -t to_port < <(git -C "$src" diff --no-ext-diff --numstat -I 'x-release-please-version' \
      "$previous" "$commit" -- "${ported[@]}" | cut -f3)
    if [ ${#to_port[@]} -gt 0 ]; then
      echo
      echo "Changed upstream since ${previous:0:7} in files ported by hand, to review and port:"
      printf -- "- \`%s\`\n" "${to_port[@]}"
    fi
  else
    echo
    echo "Cannot compare hand-ported files: ${previous:0:7} is not in $src (shallow clone?)."
  fi
fi
if [ -n "${GITHUB_OUTPUT:-}" ]; then
  echo "to_port=${#to_port[@]}" >>"$GITHUB_OUTPUT"
fi
