#!/usr/bin/env bash
# lifeos/tools.json must match what tool-selection.nix decides today.
set -eu
cd "$(dirname "${BASH_SOURCE[0]}")/.."
diff <(nix eval --json .#lifeosTools | jq .) lifeos/tools.json \
  || { echo "lifeos/tools.json is stale: nix eval --json .#lifeosTools | jq . > lifeos/tools.json" >&2; exit 1; }
