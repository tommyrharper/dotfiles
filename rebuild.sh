#!/usr/bin/env bash
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

# Same gate bootstrap.sh runs, and for the same reason: this picks the flake
# output built below, so a missing or bogus .env must stop the rebuild before
# it touches anything. See .env.example and setup-env.sh.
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
  # -f /etc/gitconfig, not --system: --system resolves per-git-binary and can
  # land in a nix store path a wrapped git considers "system", not the fixed
  # path Nix's own libgit2 fetcher reads.
  sudo git config -f /etc/gitconfig --get-all safe.directory 2>/dev/null | grep -qx "$DIR" \
    || sudo git config -f /etc/gitconfig --add safe.directory "$DIR"
  # --impure plus DOTFILES_USER: flake.nix reads the username from the
  # environment (see setup-env.sh), and sudo's env_reset would otherwise drop
  # it before nix evaluates.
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
  # No sudo: standalone home-manager runs entirely as the normal user, so the
  # exported DOTFILES_USER reaches nix as-is. --impure is what lets flake.nix
  # read it (see setup-env.sh).
  if [ "$DOTFILES_SETUP" = csd3 ]; then
    # No home-manager on the host's PATH there: it runs inside nix-portable.
    # shellcheck source=csd3/nix-portable.sh
    . "$DIR/csd3/nix-portable.sh"
    # "$DIR", not ~/.dotfiles: nix-portable's Nix (2.20) refuses a flake
    # reached through a symlink ("not a directory").
    dotfiles_csd3_home_manager "$DIR" switch --impure \
      --flake "$DIR#${DOTFILES_USER}@${LINUX_SYSTEM}${DOTFILES_FLAKE_SUFFIX}"
    # In the background: deleting one old nixpkgs takes NFS ~20 minutes.
    echo "==> Clearing old generations and unused store paths (log: ~/.nix-portable/gc.log)"
    # shellcheck disable=SC2016  # expanded by the inner bash
    nohup setsid bash -c '. "$1/csd3/nix-portable.sh"; dotfiles_csd3_gc "$1"' _ "$DIR" \
      >~/.nix-portable/gc.log 2>&1 </dev/null &
    exit
  fi
  exec home-manager switch --impure \
    --flake ~/.dotfiles#"${DOTFILES_USER}@${LINUX_SYSTEM}${DOTFILES_FLAKE_SUFFIX}"
else
  echo "Unsupported OS: $OS (this repo supports macOS and Ubuntu 22.04 LTS)" >&2
  exit 1
fi
