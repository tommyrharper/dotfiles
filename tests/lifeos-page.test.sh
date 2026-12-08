#!/usr/bin/env bash
# The LifeOS page reads tools.nix with its own parser: fail if an entry no longer parses.
set -eu
cd "$(dirname "${BASH_SOURCE[0]}")/.."
python3 lifeos/page.py test
