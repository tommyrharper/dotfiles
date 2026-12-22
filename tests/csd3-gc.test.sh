#!/usr/bin/env bash
# CSD3's store cleanup must keep nix-portable's own Nix, which it leaves unregistered.
set -u

# shellcheck source=tests/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

tmp=$(dotfiles_test_tmproot csd3-gc)
hash=$(printf 'a%.0s' {1..32})
nix="/nix/store/$hash-nix-2.20.6"
git="/nix/store/$hash-git-minimal-2.44.0"
input="/nix/store/$hash-source"
roots="$tmp/.nix-portable/nix/var/nix/gcroots/nix-portable"

# The real one is a shell script with these two lines in it, then binary data.
cat > "$tmp/np" <<EOF
#!/bin/sh
echo "\$*" >> "$tmp/calls"
case "\$*" in
  "nix-store --load-db") cat > "$tmp/loaded"; [ ! -e "$tmp/load-fails" ] ;;
  "nix flake archive "*) echo '{"inputs":{"nixpkgs":{"path":"$input"}}}' ;;
esac
exit
    reg="$nix
sha256:0
1

0"
PATH="$git/bin:\$PATH"
EOF
chmod +x "$tmp/np"

gc() {
  env -u SLURM_JOB_ID NP_LOCATION="$tmp" DOTFILES_CSD3_NP="$tmp/np" \
    bash -c '. "$1/csd3/nix-portable.sh"; dotfiles_csd3_gc "$1"' _ "$ROOT"
}

mkdir -p "$roots"
ln -s /nix/store/old-input "$roots/old-input"
gc || fail "cleanup failed"
[ "$(cat "$tmp/loaded")" = "$(printf '%s\nsha256:0\n1\n\n0' "$nix")" ] \
  || fail "nix-portable's registration not loaded as is, got: $(cat "$tmp/loaded")"
for path in "$nix" "$git" "$input"; do
  [ "$(readlink "$roots/${path##*/}")" = "$path" ] || fail "$path is not a GC root"
done
[ ! -L "$roots/old-input" ] || fail "a previous flake input is still a GC root"
[ "$(tail -n1 "$tmp/calls")" = "nix-collect-garbage --quiet --delete-older-than 7d" ] \
  || fail "garbage must be collected last, got: $(cat "$tmp/calls")"

: > "$tmp/calls"
touch "$tmp/load-fails"
gc && fail "cleanup must fail when the registration does not load"
assert_not_contains "$(cat "$tmp/calls")" nix-collect-garbage "nothing may be deleted when the registration does not load"

: > "$tmp/calls"
sed -i.bak 's/reg=/other=/' "$tmp/np"
gc 2>/dev/null && fail "cleanup must fail when nix-portable carries no registration"
[ ! -s "$tmp/calls" ] || fail "nothing may run when nix-portable carries no registration"

pass "CSD3 store cleanup roots nix-portable's own paths and the flake inputs first"
