#!/usr/bin/env bash
# Askpass mode of home/.local/bin/ssh-mfa: right secret for each login prompt.
set -u

# shellcheck source=tests/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

tmp=$(dotfiles_test_tmproot ssh-mfa)
mkdir -p "$tmp/bin" "$tmp/creds"
printf 'hunter2\n' > "$tmp/creds/password"
printf 'JBSWY3DPEHPK3PXP\n' > "$tmp/creds/totp"
printf '#!/bin/sh\n[ "$*" = "--totp -b JBSWY3DPEHPK3PXP" ] && echo 123456\n' > "$tmp/bin/oathtool"
chmod +x "$tmp/bin/oathtool"

askpass() { PATH="$tmp/bin:$PATH" SSH_MFA_CREDS="$tmp/creds" "$ROOT/home/.local/bin/ssh-mfa" "$1"; }

[ "$(askpass "Password: ")" = hunter2 ] || fail "password prompt not answered"
[ "$(askpass "(user@host) Password: ")" = hunter2 ] || fail "prefixed password prompt not answered"
[ "$(askpass "TOTP Verification Code: ")" = 123456 ] || fail "TOTP prompt not answered"
[ "$(cat "$tmp/creds/.last-step")" = $(( $(date +%s) / 30 )) ] || fail "used TOTP step not recorded"
askpass "Are you sure you want to continue connecting (yes/no)?" 2>/dev/null &&
  fail "unknown prompt must fail, not guess"

# --exec: prog inherits askpass env pointing at the host's ssh user's creds.
printf '#!/bin/sh\n[ "$1" = -T ] && [ "$2" = -G ] && echo "user th-test"\n' > "$tmp/bin/ssh"
chmod +x "$tmp/bin/ssh"
env_out=$(PATH="$tmp/bin:$PATH" XDG_CONFIG_HOME="$tmp/cfg" "$ROOT/home/.local/bin/ssh-mfa" --exec somehost env)
assert_contains "$env_out" "SSH_MFA_CREDS=$tmp/cfg/ssh-mfa/th-test" "--exec must point SSH_MFA_CREDS at the ssh user's creds"
assert_contains "$env_out" "SSH_ASKPASS_REQUIRE=force" "--exec must force SSH_ASKPASS"
assert_contains "$env_out" "SSH_ASKPASS=$ROOT/home/.local/bin/ssh-mfa" "--exec must use ssh-mfa as SSH_ASKPASS"

pass "ssh-mfa askpass answers password and TOTP prompts; --exec wires askpass env"
