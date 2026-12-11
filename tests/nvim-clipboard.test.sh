#!/usr/bin/env bash
# Over SSH, and in every herdr pane (they inherit SSH_CONNECTION), LazyVim turns
# clipboard sync off, so a yank never reaches the local clipboard. options.lua
# swaps in a copy-only OSC 52 provider. This checks that a plain yank lands in
# "+, and that reading "+ returns at once: herdr never answers an OSC 52 read,
# and which-key reads "+ for its `"` preview, so a real read hangs nvim.
set -u
# shellcheck source=tests/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

command -v nvim >/dev/null 2>&1 || { echo "skip: nvim not installed"; exit 0; }
[ -d "${XDG_DATA_HOME:-$HOME/.local/share}/nvim/lazy/LazyVim" ] \
  || { echo "skip: LazyVim not cloned yet - open nvim once"; exit 0; }

# User VeryLazy is fired by hand: lazy.nvim only emits it once a UI attaches,
# and LazyVim restores 'clipboard' there.
got=$(SSH_CONNECTION="192.0.2.1 50000 192.0.2.2 22" XDG_CONFIG_HOME="$ROOT/home/.config" \
  nvim --headless -i NONE \
  -c 'lua vim.api.nvim_exec_autocmds("User", {pattern="VeryLazy", modeline=false})' \
  -c 'call setline(1, "probe")' -c 'normal! yy' \
  -c 'lua local t = vim.uv.hrtime(); local r = vim.fn.getreg("+")
    io.stdout:write(table.concat({ vim.o.clipboard, vim.fn["provider#clipboard#Executable"](),
      vim.inspect(r), math.floor((vim.uv.hrtime() - t) / 1e6) }, "|"))' \
  +'qa!' 2>/dev/null)

IFS='|' read -r clipboard provider reg ms <<< "$got"
[ "$clipboard" = unnamedplus ] || fail "over SSH 'clipboard' is '$clipboard', want unnamedplus"
[ "$provider" = "OSC 52 (copy only)" ] || fail "over SSH clipboard provider is '$provider'"
[ "$reg" = '"probe\n"' ] || fail "yy did not land in \"+: got $reg"
[ "$ms" -lt 1000 ] 2>/dev/null || fail "reading \"+ took ${ms}ms; it must not wait on the terminal"

pass "over SSH a yank goes to \"+ via OSC 52, and reading \"+ never blocks"
