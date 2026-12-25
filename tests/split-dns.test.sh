#!/usr/bin/env bash
# Covers split-dns.sh: split-dns.private lines become resolver files, stale
# ones it wrote are removed, and foreign files are never touched.
set -u

# shellcheck source=tests/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

if ! git -C "$ROOT" check-ignore -q split-dns.private; then
  fail "split-dns.private is not gitignored"
fi

tmp="$(dotfiles_test_tmproot)"
dir="$tmp/resolver"
config="$tmp/split-dns.private"
mkdir -p "$dir"
echo "nameserver 1.1.1.1" >"$dir/foreign.example"

cat >"$config" <<'EOF'
# comment
a.example.io 100.64.0.1

b.example.io fd7a:115c:a1e0::53
EOF
bash "$ROOT/split-dns.sh" "$config" "$dir" || fail "valid config exited non-zero"
assert_contains "$(cat "$dir/a.example.io")" "nameserver 100.64.0.1" "a.example.io not written"
assert_contains "$(cat "$dir/b.example.io")" "nameserver fd7a:115c:a1e0::53" "b.example.io not written"

echo "b.example.io 100.64.0.2" >"$config"
bash "$ROOT/split-dns.sh" "$config" "$dir" || fail "second sync exited non-zero"
[ -e "$dir/a.example.io" ] && fail "removed domain was not cleaned up"
assert_contains "$(cat "$dir/b.example.io")" "nameserver 100.64.0.2" "changed nameserver not applied"
[ "$(cat "$dir/foreign.example")" = "nameserver 1.1.1.1" ] || fail "foreign resolver file was modified"

printf '../evil 100.64.0.1\nforeign.example 100.64.0.1\nok.example.io not-an-ip\n' >"$config"
bash "$ROOT/split-dns.sh" "$config" "$dir" 2>/dev/null && fail "bad lines did not exit non-zero"
[ -e "$tmp/evil" ] && fail "path traversal domain was written"
[ "$(cat "$dir/foreign.example")" = "nameserver 1.1.1.1" ] || fail "foreign resolver file was overwritten"
[ -e "$dir/ok.example.io" ] && fail "invalid nameserver was written"

printf 'a.example.io 100.64.0.1\nb.example.io 100.64.0.2' >"$config"
bash "$ROOT/split-dns.sh" "$config" "$dir" || fail "config without a final newline exited non-zero"
[ -e "$dir/b.example.io" ] || fail "last line without a newline was dropped"

rm "$config"
bash "$ROOT/split-dns.sh" "$config" "$dir" || fail "missing config exited non-zero"
[ -e "$dir/b.example.io" ] && fail "managed files not removed when config is missing"

pass "split-dns.sh syncs resolver files"
