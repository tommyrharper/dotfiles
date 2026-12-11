#!/bin/bash
# Syncs macOS per-domain resolvers from split-dns.private: each "<domain>
# <nameserver>" line becomes /etc/resolver/<domain>, which macOS applies to
# that domain and every subdomain. Files this script wrote but no longer
# listed are removed; files it did not write are never touched.
#
#   split-dns.sh <config> [resolver-dir]
set -u

config="$1"
dir="${2:-/etc/resolver}"
marker="# managed by dotfiles split-dns.private"

mkdir -p "$dir"
for f in "$dir"/*; do
  [ -f "$f" ] && grep -qxF "$marker" "$f" && rm -f "$f"
done

[ -f "$config" ] || exit 0

status=0
while read -r domain nameserver _; do
  case "$domain" in "" | \#*) continue ;; esac
  if ! [[ "$domain" =~ ^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$ ]] ||
    ! [[ "${nameserver:-}" =~ ^[0-9A-Fa-f:.]+$ ]]; then
    echo "split-dns: skipping malformed line: $domain ${nameserver:-}" >&2
    status=1
    continue
  fi
  if [ -e "$dir/$domain" ]; then
    echo "split-dns: $dir/$domain exists and is not ours, leaving it" >&2
    status=1
    continue
  fi
  printf '%s\nnameserver %s\n' "$marker" "$nameserver" >"$dir/$domain"
done <"$config"

exit "$status"
