#!/usr/bin/env bash
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

# First, as it picks the flake output built below (setup-env.sh).
# shellcheck source=setup-env.sh
. "$DIR/setup-env.sh"
dotfiles_require_setup_env "$DIR"

ln -sfn "$DIR" ~/.dotfiles

OS="$(uname -s)"
if [ "$OS" = Darwin ]; then
  HOST_LABEL="$(sed -nE 's/^[[:space:]]*hostLabel = "([^"]+)";.*/\1/p' "$DIR/flake.nix" | head -n1)"
  if [ -z "$HOST_LABEL" ]; then
    echo "Could not find the single \"hostLabel = \" line in flake.nix." >&2
    echo "Edit flake.nix yourself before continuing." >&2
    exit 1
  fi
  # Not --system: a wrapped git's can be in the nix store, not where Nix's libgit2
  # reads.
  sudo git config -f /etc/gitconfig --get-all safe.directory 2>/dev/null | grep -qx "$DIR" \
    || sudo git config -f /etc/gitconfig --add safe.directory "$DIR"
  # flake.nix reads DOTFILES_USER, hence --impure (setup-env.sh); `sudo env` because
  # env_reset drops it.
  exec sudo env DOTFILES_USER="$DOTFILES_USER" \
    /run/current-system/sw/bin/darwin-rebuild switch --impure \
    --flake ~/.dotfiles#"${HOST_LABEL}${DOTFILES_FLAKE_SUFFIX}"
elif [ "$OS" = Linux ]; then
  case "$(uname -m)" in
    x86_64) LINUX_SYSTEM=x86_64-linux ;;
    aarch64|arm64) LINUX_SYSTEM=aarch64-linux ;;
    *)
      echo "Unsupported Linux architecture: $(uname -m)" >&2
      exit 1
      ;;
  esac
  # No sudo, so the exported DOTFILES_USER reaches nix; --impure lets flake.nix read it.
  exec home-manager switch --impure \
    --flake ~/.dotfiles#"${DOTFILES_USER}@${LINUX_SYSTEM}${DOTFILES_FLAKE_SUFFIX}"
else
  echo "Unsupported OS: $OS (this repo supports macOS and Ubuntu 22.04 LTS)" >&2
  exit 1
fi
