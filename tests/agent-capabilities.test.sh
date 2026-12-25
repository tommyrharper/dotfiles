#!/usr/bin/env bash
# agent-capabilities.sh check/sync against a fixture $HOME and stub `skills`/`claude`;
# never touches real skills or plugin state.
set -u

# shellcheck source=tests/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

if ! command -v nix >/dev/null 2>&1; then
  echo "skip: nix not found for TOML parsing (builtins.fromTOML)"
  exit 0
fi
if ! command -v jq >/dev/null 2>&1; then
  echo "skip: jq not found"
  exit 0
fi

SCRIPT="$ROOT/agent-capabilities.sh"
TMP_ROOT=$(dotfiles_test_tmproot agent-capabilities)
FIXTURE_HOME="$TMP_ROOT/home"
FIXTURE_BIN="$TMP_ROOT/bin"
FIXTURE_MANIFEST="$TMP_ROOT/fixture.toml"
CALL_LOG="$TMP_ROOT/calls.log"

mkdir -p "$FIXTURE_HOME/.agents/skills" "$FIXTURE_HOME/.claude/skills" "$FIXTURE_BIN"
: >"$CALL_LOG"

cat >"$FIXTURE_MANIFEST" <<'EOF'
[[capability]]
name = "fixture-skill"
kind = "skill"
source = "acme/fixture-skill"
targets = ["codex", "claude", "opencode"]

[[capability]]
name = "fixture-local-skill"
kind = "skill"
source = "local"
targets = ["codex"]

[[capability]]
name = "fixture-plugin"
kind = "plugin"
source = "acme/fixture-plugin"
id = "fixture-plugin@acme"
targets = ["claude"]

[[capability]]
name = "fixture-orphan-plugin"
kind = "plugin"
source = "acme/fixture-orphan-plugin"
id = "fixture-orphan-plugin@acme"
targets = ["opencode"]
EOF

# --- stub CLIs: log every call, answer canned data, never touch the network -
cat >"$FIXTURE_BIN/skills" <<EOF
#!/usr/bin/env bash
echo "skills \$*" >>"$CALL_LOG"
if [ "\$1" = "ls" ]; then
  echo '[{"name":"fixture-skill","agents":["Codex"]},{"name":"undeclared-skill","agents":["Codex"]}]'
  exit 0
fi
if [ "\$1" = "add" ]; then
  skill_name="\${2##*/}"
  shift 2
  while [ "\$#" -gt 0 ]; do
    if [ "\$1" = "--agent" ]; then
      shift
      while [ "\$#" -gt 0 ] && [[ "\$1" != -* ]]; do
        case "\$1" in
          codex)
            mkdir -p "$FIXTURE_HOME/.agents/skills/\$skill_name"
            echo "installed" > "$FIXTURE_HOME/.agents/skills/\$skill_name/SKILL.md"
            ;;
          claude-code)
            mkdir -p "$FIXTURE_HOME/.claude/skills/\$skill_name"
            echo "installed" > "$FIXTURE_HOME/.claude/skills/\$skill_name/SKILL.md"
            ;;
        esac
        shift
      done
      continue
    fi
    shift
  done
  exit 0
fi
exit 0
EOF

cat >"$FIXTURE_BIN/claude" <<EOF
#!/usr/bin/env bash
echo "claude \$*" >>"$CALL_LOG"
if [ "\$1" = "plugin" ] && [ "\$2" = "list" ]; then
  echo '[{"id":"fixture-plugin@acme","enabled":true}]'
  exit 0
fi
exit 0
EOF
chmod +x "$FIXTURE_BIN/skills" "$FIXTURE_BIN/claude"

run_caps() {
  HOME="$FIXTURE_HOME" PATH="$FIXTURE_BIN:$PATH" "$SCRIPT" "$@"
}

# --- manifest parsing ---------------------------------------------------

count=$(nix eval --impure --json --expr "builtins.fromTOML (builtins.readFile \"$FIXTURE_MANIFEST\")" | jq '.capability | length')
[ "$count" = "4" ] || fail "expected 4 fixture capabilities, got $count"
pass "manifest parses all declared capabilities"

# --- per-target resolution: installed on codex, missing on claude -------

: >"$CALL_LOG"
mkdir -p "$FIXTURE_HOME/.agents/skills/fixture-skill" "$FIXTURE_HOME/.agents/skills/undeclared-skill"
check_json=$(run_caps check --json --manifest "$FIXTURE_MANIFEST")

codex_status=$(jq -r '.[] | select(.name=="fixture-skill" and .target=="codex") | .status' <<<"$check_json")
claude_status=$(jq -r '.[] | select(.name=="fixture-skill" and .target=="claude") | .status' <<<"$check_json")
[ "$codex_status" = "installed" ] || fail "expected fixture-skill/codex installed, got $codex_status"
[ "$claude_status" = "declared-but-missing" ] || fail "expected fixture-skill/claude missing, got $claude_status"
pass "check resolves install state independently per target"

# --- installed-but-undeclared -------------------------------------------

undeclared=$(jq -r '.[] | select(.name=="undeclared-skill") | .status' <<<"$check_json")
[ "$undeclared" = "installed-but-undeclared" ] || fail "expected undeclared-skill to be flagged, got '$undeclared'"
pass "check flags skills present on disk but absent from the manifest"

# --- manual-action-required: local source, unsupported plugin target ----

local_status=$(jq -r '.[] | select(.name=="fixture-local-skill") | .status' <<<"$check_json")
[ "$local_status" = "manual-action-required" ] || fail "expected local-source skill to be manual-action-required, got $local_status"

orphan_status=$(jq -r '.[] | select(.name=="fixture-orphan-plugin") | .status' <<<"$check_json")
[ "$orphan_status" = "manual-action-required" ] || fail "expected plugin with no plugin-CLI target to be manual-action-required, got $orphan_status"
pass "check reports manual-action-required for local-source skills and unsupported plugin targets"

# --- stale lock entries ---------------------------------------------------

cat >"$FIXTURE_HOME/.agents/.skill-lock.json" <<'EOF'
{"skills": {"fixture-skill": {"source": "acme/fixture-skill"}, "stale-ghost": {"source": "acme/ghost"}}}
EOF
check_json=$(run_caps check --json --manifest "$FIXTURE_MANIFEST")
stale_status=$(jq -r '.[] | select(.name=="stale-ghost") | .status' <<<"$check_json")
[ "$stale_status" = "stale-lock-entry" ] || fail "expected stale-ghost to be flagged stale, got '$stale_status'"
not_stale=$(jq -r '[.[] | select(.name=="fixture-skill" and .status=="stale-lock-entry")] | length' <<<"$check_json")
[ "$not_stale" = "0" ] || fail "fixture-skill has a matching directory and must not be reported stale"
pass "check detects a lock entry with no matching on-disk skill directory"
rm -f "$FIXTURE_HOME/.agents/.skill-lock.json"

# --- sync refuses to touch a pre-existing, never-synced target -----------

: >"$CALL_LOG"
out=$(run_caps sync --manifest "$FIXTURE_MANIFEST" --only skill 2>&1)
assert_contains "$out" "target 'codex' exists" "sync should refuse an unmanaged pre-existing codex skill dir without --force"
assert_contains "$(cat "$CALL_LOG")" "skills add acme/fixture-skill -g --agent claude-code -y" "sync should still install the eligible claude target"
assert_not_contains "$(cat "$CALL_LOG")" "opencode" "sync must never pass opencode to the skills CLI"
pass "sync refuses unmanaged target directories without blocking eligible targets"

# --- sync --force adopts it, records state, is idempotent ----------------

: >"$CALL_LOG"
out=$(run_caps sync --manifest "$FIXTURE_MANIFEST" --only skill --force 2>&1)
assert_contains "$out" "synced: skill 'fixture-skill'" "forced sync should report success"
assert_contains "$(cat "$CALL_LOG")" "skills add acme/fixture-skill" "forced sync should call \`skills add\` with the declared source"
assert_contains "$(cat "$CALL_LOG")" "codex claude-code" "forced sync should target codex and claude"
assert_not_contains "$(cat "$CALL_LOG")" "opencode" "forced sync must not pass opencode to the skills CLI"
pass "sync --force adopts a pre-existing directory and calls the skills CLI"

echo "hand-edited" >"$FIXTURE_HOME/.claude/skills/fixture-skill/local-change.md"
: >"$CALL_LOG"
out=$(run_caps sync --manifest "$FIXTURE_MANIFEST" --only skill 2>&1)
assert_contains "$out" "target 'claude' has local modifications" "sync should detect drift from the recorded claude hash"
assert_contains "$(cat "$CALL_LOG")" "skills add acme/fixture-skill -g --agent codex -y" "sync should continue with the unmodified codex target"
assert_not_contains "$(cat "$CALL_LOG")" "claude-code" "sync must not overwrite the modified claude target without --force"
pass "sync protects claude target modifications independently"

: >"$CALL_LOG"
out=$(run_caps sync --manifest "$FIXTURE_MANIFEST" --only skill --force 2>&1)
assert_contains "$out" "synced: skill 'fixture-skill'" "forced sync should re-adopt the modified claude target"
pass "sync --force re-adopts modified target directories"

# --- local modification after a recorded sync skips only that target -----

echo "hand-edited" >"$FIXTURE_HOME/.agents/skills/fixture-skill/local-change.md"
: >"$CALL_LOG"
out=$(run_caps sync --manifest "$FIXTURE_MANIFEST" --only skill 2>&1)
assert_contains "$out" "target 'codex' has local modifications" "sync should detect drift from the recorded codex hash"
assert_contains "$(cat "$CALL_LOG")" "skills add acme/fixture-skill -g --agent claude-code -y" "sync should continue with the unmodified claude target"
assert_not_contains "$(cat "$CALL_LOG")" " --agent codex" "sync must not overwrite the modified codex target without --force"
pass "sync skips only the target modified since the last sync"

out=$(run_caps sync --manifest "$FIXTURE_MANIFEST" --only skill --dry-run 2>&1)
assert_contains "$out" "target 'codex' has local modifications" "dry-run should still report the modified codex target"
assert_not_contains "$out" "opencode" "dry-run must not show opencode as a skills CLI target"
pass "dry-run omits opencode from skills CLI targets"

# --- local-source skills always report manual action, never call skills --

: >"$CALL_LOG"
out=$(run_caps sync --manifest "$FIXTURE_MANIFEST" --only skill --force 2>&1)
assert_contains "$out" "manual-action-required: skill 'fixture-local-skill'" "local-source skill must report manual action"
assert_not_contains "$(cat "$CALL_LOG")" "fixture-local-skill" "sync must never call the skills CLI for a local-source entry"
pass "sync reports manual-action-required for local-source skills instead of guessing a source"

# --- plugin sync: already installed is a no-op, otherwise installs -------

: >"$CALL_LOG"
out=$(run_caps sync --manifest "$FIXTURE_MANIFEST" --only plugin 2>&1)
assert_contains "$out" "already installed: plugin 'fixture-plugin'" "already-installed plugin should be a no-op"
assert_not_contains "$(cat "$CALL_LOG")" "marketplace add" "sync must not reinstall an already-installed plugin"
assert_not_contains "$(cat "$CALL_LOG")" "plugin install" "sync must not reinstall an already-installed plugin"
pass "plugin sync is idempotent against an already-installed plugin"

cat >"$FIXTURE_BIN/claude" <<EOF
#!/usr/bin/env bash
echo "claude \$*" >>"$CALL_LOG"
if [ "\$1" = "plugin" ] && [ "\$2" = "list" ]; then
  echo '[]'
  exit 0
fi
exit 0
EOF
: >"$CALL_LOG"
out=$(run_caps sync --manifest "$FIXTURE_MANIFEST" --only plugin 2>&1)
assert_contains "$out" "synced: plugin 'fixture-plugin'" "missing plugin should be installed"
assert_contains "$(cat "$CALL_LOG")" "plugin marketplace add acme/fixture-plugin" "sync should add the declared marketplace"
assert_contains "$(cat "$CALL_LOG")" "plugin install fixture-plugin@acme" "sync should install the declared plugin id"
pass "plugin sync installs a declared-but-missing plugin via the claude plugin CLI"

# --- codex plugins: "not installed" is not installed -----------------------

cat >"$FIXTURE_BIN/codex" <<'EOF'
#!/usr/bin/env bash
echo 'PLUGIN      STATUS              VERSION  PATH'
echo 'here@acme   installed, enabled  1.0.0    /x'
echo 'gone@acme   not installed                /y'
EOF
chmod +x "$FIXTURE_BIN/codex"
for id in here gone; do
  printf '[[capability]]\nname = "%s"\nkind = "plugin"\nsource = "acme/%s"\nid = "%s@acme"\ntargets = ["codex"]\n' "$id" "$id" "$id"
done >"$TMP_ROOT/codex.toml"
statuses=$(run_caps check --json --manifest "$TMP_ROOT/codex.toml" \
  | jq -r '.[] | select(.target == "codex" and .kind == "plugin") | "\(.name)=\(.status)"')
assert_contains "$statuses" "here=installed" "an installed codex plugin should be installed, got $statuses"
assert_contains "$statuses" "gone=declared-but-missing" "a plugin codex lists as not installed is missing, got $statuses"
pass "check tells codex's installed plugins from the ones it only offers"

# --- a linked claude skill is hashed through the link ----------------------

rm -rf "$FIXTURE_HOME/.claude/skills/fixture-skill"
ln -s ../../.agents/skills/fixture-skill "$FIXTURE_HOME/.claude/skills/fixture-skill"
run_caps sync --manifest "$FIXTURE_MANIFEST" --only skill --force >/dev/null 2>&1
echo "edited again" >"$FIXTURE_HOME/.claude/skills/fixture-skill/local-change.md"
: >"$CALL_LOG"
out=$(run_caps sync --manifest "$FIXTURE_MANIFEST" --only skill 2>&1)
assert_contains "$out" "target 'claude' has local modifications" "an edit behind claude's link should be detected"
assert_not_contains "$(cat "$CALL_LOG")" "skills add" "sync must not overwrite a linked skill that was edited"
pass "sync protects a claude skill that is a link"

pass "agent-capabilities.sh check/sync behave correctly against fixtures"
