#!/usr/bin/env bash
# Option/Alt + Left/Right must move by word in every pane, including `herdr --remote`
# ones. EDITOR=nvim makes zsh's keymap viins, where Esc-b/Esc-f are unbound.
set -u

# shellcheck source=tests/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

if ! command -v nix >/dev/null 2>&1; then
  echo "skip: nix not found for Home Manager zsh evaluation"
  exit 0
fi

if ! command -v zsh >/dev/null 2>&1; then
  echo "skip: zsh not found for shell binding evaluation"
  exit 0
fi

TMP_ROOT=$(dotfiles_test_tmproot zsh-word-nav)
TEST_HOME="$TMP_ROOT/home"
ZDOTDIR="$TMP_ROOT/zdotdir"
mkdir -p "$TEST_HOME" "$ZDOTDIR"

nix eval --impure --raw \
  "$ROOT#darwinConfigurations.mac.config.home-manager.users.${FLAKE_USER}.programs.zsh.initContent" \
  >"$ZDOTDIR/.zshrc"

# Real EDITOR on purpose: unset, zsh picks emacs, where Esc-b/Esc-f are pre-bound
# and the test passes for the wrong reason.
lookup() {
  HOME="$TEST_HOME" ZDOTDIR="$ZDOTDIR" EDITOR=nvim zsh -ic "bindkey '$1'" 2>/dev/null
}

# `main` is viins on a bare box but emacs on macOS (/etc/zshrc runs `bindkey -e`),
# so check the four sequences are bound in whatever `main` is. On emacs the CSI pair
# is the half only this config provides.
keymap=$(HOME="$TEST_HOME" ZDOTDIR="$ZDOTDIR" EDITOR=nvim zsh -ic 'bindkey -lL main' 2>/dev/null)
[ -n "$keymap" ] \
  || fail "could not read the main keymap; zsh did not start with this config, so nothing below is being tested"

# Esc-b/Esc-f is what wezterm.lua sends; CSI 1;3D/1;3C is what a terminal sends
# for a modified arrow when nothing remaps it. Either can arrive, so bind both.
check() {
  local seq=$1 widget=$2 actual
  actual=$(lookup "$seq")
  assert_contains "$actual" "$widget" \
    "$seq is not bound to $widget (got: ${actual:-nothing}); Option+arrow will leave insert mode instead of moving a word"
}

check '^[b' backward-word
check '^[f' forward-word
check '^[[1;3D' backward-word
check '^[[1;3C' forward-word

pass "Option+arrow word navigation is bound in both encodings under EDITOR=nvim"
