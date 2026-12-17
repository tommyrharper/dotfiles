#!/usr/bin/env bash
# gh must not see the agent vars, or it appends a `gh event listen` hint to pr
# create/view output that agents re-read every turn and never use.
set -u

# shellcheck source=tests/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

if ! command -v nix >/dev/null 2>&1; then
  echo "skip: nix not found for Home Manager zsh evaluation"
  exit 0
fi

if ! ZSH_BIN=$(command -v zsh); then
  echo "skip: zsh not found for shell function evaluation"
  exit 0
fi

TMP_ROOT=$(dotfiles_test_tmproot zsh-gh-agent-hint)
TEST_HOME="$TMP_ROOT/home"
ZDOTDIR="$TMP_ROOT/zdotdir"
STUB_BIN="$TMP_ROOT/bin"
mkdir -p "$TEST_HOME" "$ZDOTDIR" "$STUB_BIN"

nix eval --impure --raw \
  "$ROOT#darwinConfigurations.mac.config.home-manager.users.${FLAKE_USER}.programs.zsh.initContent" \
  >"$ZDOTDIR/.zshrc"

cat >"$STUB_BIN/gh" <<'EOF'
#!/bin/sh
echo "AI_AGENT=[${AI_AGENT-}] CLAUDECODE=[${CLAUDECODE-}] args=[$*]"
EOF
chmod +x "$STUB_BIN/gh"

out=$(HOME="$TEST_HOME" ZDOTDIR="$ZDOTDIR" PATH="$STUB_BIN:/usr/bin:/bin" \
  AI_AGENT=claude-code CLAUDECODE=1 "$ZSH_BIN" -ic 'gh pr view 1' 2>/dev/null)
assert_contains "$out" "AI_AGENT=[] CLAUDECODE=[]" \
  "gh still sees the agent vars, so it prints its event-listen hint (got: $out)"
assert_contains "$out" "args=[pr view 1]" "the gh function dropped its arguments (got: $out)"

pass "gh runs without the agent vars and keeps its arguments"
