#!/usr/bin/env bash
# tdf must show pages inside a herdr pane, and must keep working outside one.
#
# The trap: tdf trusts TERM_PROGRAM over the terminal's kitty reply
# (ratatui-image rev 9564ae6), so in herdr, which inherits WezTerm's, it sends
# iTerm2 images herdr drops: every page blank. herdr answers the kitty query
# (`_Gi=31;OK`), so hiding TERM_PROGRAM is enough. Outside herdr iTerm2 works.
# A stub stands in for tdf.
set -u

# shellcheck source=tests/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

if ! command -v nix >/dev/null 2>&1; then
  echo "skip: nix not found for Home Manager zsh evaluation"
  exit 0
fi

# Resolved now: the zsh calls below narrow PATH, and zsh may live only in the Nix profile.
if ! ZSH_BIN=$(command -v zsh); then
  echo "skip: zsh not found for shell function evaluation"
  exit 0
fi

TMP_ROOT=$(dotfiles_test_tmproot zsh-tdf-herdr)
TEST_HOME="$TMP_ROOT/home"
ZDOTDIR="$TMP_ROOT/zdotdir"
STUB_BIN="$TMP_ROOT/bin"
mkdir -p "$TEST_HOME" "$ZDOTDIR" "$STUB_BIN"

nix eval --impure --raw \
  "$ROOT#darwinConfigurations.mac.config.home-manager.users.${FLAKE_USER}.programs.zsh.initContent" \
  >"$ZDOTDIR/.zshrc"

# Stands in for tdf: reports the TERM_PROGRAM it inherited, which is the whole
# input to tdf's protocol choice, plus its arguments so the wrapper is shown to
# pass them through.
cat >"$STUB_BIN/tdf" <<'EOF'
#!/bin/sh
echo "TERM_PROGRAM=[${TERM_PROGRAM-unset}] args=[$*]"
EOF
chmod +x "$STUB_BIN/tdf"

run_zsh() {
  local herdr_env=$1 cmd=$2
  HOME="$TEST_HOME" ZDOTDIR="$ZDOTDIR" PATH="$STUB_BIN:/usr/bin:/bin" \
    TERM_PROGRAM=WezTerm HERDR_ENV="$herdr_env" "$ZSH_BIN" -ic "$cmd" 2>/dev/null
}

in_herdr=$(run_zsh 1 'tdf some.pdf')
assert_contains "$in_herdr" "TERM_PROGRAM=[unset]" \
  "inside a herdr pane tdf still sees TERM_PROGRAM, so it emits iTerm2 images that herdr drops and every page renders blank (got: $in_herdr)"
assert_contains "$in_herdr" "args=[some.pdf]" \
  "the tdf wrapper dropped its arguments (got: $in_herdr)"

outside=$(run_zsh "" 'tdf some.pdf')
assert_contains "$outside" "TERM_PROGRAM=[WezTerm]" \
  "outside herdr the wrapper hid TERM_PROGRAM too - WezTerm renders the iTerm2 protocol itself, and suppressing it would switch tdf to a protocol WezTerm handles worse (got: $outside)"

# No tdf, no wrapper function: otherwise the wrapper's `command tdf` turns a
# plain command-not-found into a confusing failure inside env.
no_tdf=$(HOME="$TEST_HOME" ZDOTDIR="$ZDOTDIR" PATH="/usr/bin:/bin" \
  "$ZSH_BIN" -ic 'whence -w tdf' 2>/dev/null)
assert_not_contains "$no_tdf" function \
  "tdf is wrapped even with tdf absent; the wrapper should only exist when the tool does"

pass "tdf hides TERM_PROGRAM inside herdr only, keeps its arguments, and stays unwrapped without tdf"
