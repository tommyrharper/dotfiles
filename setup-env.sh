#!/usr/bin/env bash
# Reads the setup profile and username from the gitignored root .env, which flake.nix
# cannot: an untracked file never reaches the Nix store. Source it, don't run it:
#
#   . "$DIR/setup-env.sh"
#   dotfiles_require_setup_env "$DIR"   # sets DOTFILES_SETUP, BLOCKCHAIN_DEV,
#                                       # DOTFILES_FLAKE_SUFFIX, DOTFILES_USER

# Fails, touching nothing, unless $1/.env names a valid setup. Callers gate on it first:
# a machine built as the wrong profile is worse than one that refuses to start.
dotfiles_require_setup_env() {
  local dir="$1" env_file value blockchain username

  env_file="$dir/.env"
  if [ ! -f "$env_file" ]; then
    echo "Missing $env_file - this machine's setup profile has not been chosen." >&2
    echo "  cp $dir/.env.example $dir/.env" >&2
    echo "then set DOTFILES_SETUP to personal or basic and re-run." >&2
    return 1
  fi

  # Not sourced: .env is hand-edited and both callers run sudo, so a typo must not
  # execute. Last assignment wins, as in a shell.
  value="$(sed -nE 's/^[[:space:]]*(export[[:space:]]+)?DOTFILES_SETUP=["'\'']?([A-Za-z]*).*/\2/p' "$env_file" | tail -n1)"
  blockchain="$(sed -nE 's/^[[:space:]]*(export[[:space:]]+)?BLOCKCHAIN_DEV=["'\'']?([A-Za-z]*).*/\2/p' "$env_file" | tail -n1)"
  # Captured raw and validated below: truncating a malformed username would build a home
  # directory for someone who doesn't exist.
  username="$(sed -nE 's/^[[:space:]]*(export[[:space:]]+)?DOTFILES_USER=["'\'']?([^"'\''#]*).*/\2/p' "$env_file" | tail -n1)"
  username="${username%"${username##*[![:space:]]}"}"

  case "$value" in
    personal) DOTFILES_FLAKE_SUFFIX="" ;;
    basic)    DOTFILES_FLAKE_SUFFIX="-basic" ;;
    "")
      echo "DOTFILES_SETUP is not set in $env_file." >&2
      echo "Set it to personal or basic (see $dir/.env.example) and re-run." >&2
      return 1
      ;;
    *)
      echo "DOTFILES_SETUP=$value in $env_file is not a setup this repo builds." >&2
      echo "Use personal or basic (see $dir/.env.example) and re-run." >&2
      return 1
      ;;
  esac

  case "${blockchain:-false}" in
    true)  DOTFILES_FLAKE_SUFFIX="$DOTFILES_FLAKE_SUFFIX-blockchain" ;;
    false) ;;
    *)
      echo "BLOCKCHAIN_DEV=$blockchain in $env_file is not valid." >&2
      echo "Use true or false (see $dir/.env.example) and re-run." >&2
      return 1
      ;;
  esac

  # Blank means whoever is logged in. Resolved before any sudo, which resets $USER to
  # root.
  if [ -z "$username" ]; then
    username="$(id -un)"
  fi
  case "$username" in
    *[!A-Za-z0-9._-]*|"")
      echo "DOTFILES_USER=$username in $env_file is not a usable username." >&2
      echo "Use letters, digits, dot, underscore or dash, or leave it blank" >&2
      echo "to use the current login user (see $dir/.env.example)." >&2
      return 1
      ;;
  esac

  DOTFILES_SETUP="$value"
  BLOCKCHAIN_DEV="${blockchain:-false}"
  DOTFILES_USER="$username"
  export DOTFILES_SETUP BLOCKCHAIN_DEV DOTFILES_FLAKE_SUFFIX DOTFILES_USER
}
