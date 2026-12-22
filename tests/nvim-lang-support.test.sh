#!/usr/bin/env bash
# Static checks, no nvim or network:
# 1. The language set in lazyvim.json never silently shrinks (:LazyExtras rewrites it).
# 2. tools.nix keeps cargo, statix and rust-analyzer for the extras (AGENTS.md).
set -u
# shellcheck source=tests/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

extras_file="$ROOT/home/.config/nvim/lazyvim.json"
options_file="$ROOT/home/.config/nvim/lua/config/options.lua"
tools_file="$ROOT/tools.nix"

[ -r "$extras_file" ] || fail "missing $extras_file"

extras=$(cat "$extras_file")

for lang in docker git json markdown nix python rust toml typescript yaml; do
  assert_contains "$extras" "lazyvim.plugins.extras.lang.$lang" \
    "lang.$lang is no longer enabled in lazyvim.json"
done

# lua is deliberately absent: lazydev + lua_ls are LazyVim core, not an extra.
assert_not_contains "$extras" "extras.lang.lua" \
  "lang.lua is not a LazyVim extra; lua support is core"

# The couplings above.
tools=$(cat "$tools_file")
assert_contains "$extras" "extras.lang.nix" "lang.nix is not enabled"
assert_contains "$tools" 'name = "cargo"' \
  "tools.nix no longer declares cargo, so mason cannot build nil for lang.nix"
assert_contains "$tools" 'name = "statix"' \
  "tools.nix no longer declares statix; mason never installs it, so nvim-lint fails on every .nix buffer"
assert_contains "$tools" 'name = "rust-analyzer"' \
  "tools.nix no longer declares rust-analyzer; nothing else installs it for lang.rust"

# nvim-conform.test.sh checks the behaviour; this runs even without plugins installed.
assert_contains "$(cat "$options_file")" "vim.g.autoformat = false" \
  "format-on-save is no longer disabled in options.lua"

pass "lazyvim.json enables the expected languages, and tools.nix backs lang.nix/lang.rust"
