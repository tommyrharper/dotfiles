# dotfiles

Watch the walkthrough: https://youtu.be/5N-okeDdIuI

My personal Mac setup, managed with nix-darwin and home-manager.
One repo, one command, and a fresh Mac ends up configured the same way every time.
Bare Ubuntu 22.04 LTS is supported too, through standalone home-manager.

## Contributing / Using This Repo

These are my personal dotfiles, public so people can read, learn from and fork them.
Only collaborators can open PRs, and feature requests are not accepted.
Report bugs as a GitHub Issue with the bug report template.

## What you get

On macOS:

- System settings (dark mode, key repeat, dock, Finder, trackpad)
- Homebrew apps (casks and CLI tools)
- Nix user packages (ripgrep, fd, fzf, jq, lazygit, Neovim, the Rust toolchain, Hack Nerd Font, TeX Live)
- Shell (zsh, aliases, starship prompt)
- Neovim ([LazyVim](https://www.lazyvim.org/)) and WezTerm, both on the rose-pine moon theme
- Agent configs (Claude, Codex, opencode all share one AGENTS.md)

Ubuntu gets the shared shell, CLI packages, prompt, git, and symlinked dotfiles. See "Ubuntu setup".

## Prerequisites

- Apple Silicon Mac by default. On Intel, set `nixpkgs.hostPlatform = "x86_64-darwin";` in `configuration.nix`.
- Or Ubuntu 22.04 LTS, no desktop environment needed: see "Ubuntu setup" instead of the macOS steps below.

## Fresh-machine setup

Read "Make it yours" first: Homebrew cleanup can uninstall packages you already have.

```sh
git clone https://github.com/kunchenguid/dotfiles.git
cd dotfiles
cp .env.example .env
# set DOTFILES_SETUP=personal (full setup) or DOTFILES_SETUP=basic (dev tooling only)
./bootstrap.sh
```

`bootstrap.sh` refuses to run without a valid profile, installs Determinate Nix, symlinks the repo to `~/.dotfiles` (the build resolves config files through that path), marks the repo safe for root (`darwin-rebuild` runs under `sudo`, so root evaluates the flake), then runs the first `darwin-rebuild switch`.

### Validate without applying

```sh
nix flake check --no-build
DOTFILES_USER=$(id -un) nix build --impure .#darwinConfigurations.mac.system --dry-run
./test.sh
```

Use your own host label for `mac` if you renamed it. On Ubuntu, build `.#homeConfigurations."<user>@<system>".activationPackage` (e.g. `"$(id -un)@x86_64-linux"`).

`--impure` and `DOTFILES_USER` are needed because no tracked file holds the username (see "Username").

## Daily use

Edit the config files in place, then apply:

```sh
./rebuild.sh
```

To force updates/upgrades:
```
cd ~/.dotfiles
nix flake update            # or: nix flake update nixpkgs to just update nixpkgs
./rebuild.sh
brew upgrade                # only if you want fast tools moved too
```

## Ubuntu setup

Standalone home-manager, user-level only: your shell, git, starship, zoxide, and the symlinked dotfiles under `home/`. No sudo rebuild, Homebrew or system config.

```sh
git clone https://github.com/kunchenguid/dotfiles.git
cd dotfiles
cp .env.example .env   # `basic` is the usual choice on a server
./bootstrap.sh
```

As on macOS, but ending in `home-manager switch --flake ~/.dotfiles#<user>@<system>`. `<system>` is `x86_64-linux` or `aarch64-linux`, from `uname -m`; `basic` adds a `-basic` suffix.

Two extra steps need `sudo`. Without it they warn and print the manual commands instead of failing the bootstrap.

- **Login shell.** This repo configures only zsh, so under `/bin/bash` none of it is sourced: no aliases, and no `SSH_AUTH_SOCK`, so every `git pull` re-prompts for your key passphrase. The step adds the Nix zsh to `/etc/shells` and refuses to switch if that zsh does not start, since a broken login shell locks you out of SSH. Open a new SSH session to pick it up.
- **`uidmap`.** For rootless Docker, below.

### Rootless Docker

`home.nix` runs Docker as a rootless `systemd --user` service (`systemctl --user status docker`) with `DOCKER_HOST` set to `unix:///run/user/$(id -u)/docker.sock`. `pkgs.docker` ships all it needs except setuid `/usr/bin/newuidmap`, which a Nix store binary can never be. Hence the `uidmap` apt package; without it the unit dies with `newuidmap: executable file not found in $PATH`. `enable-linger` keeps the daemon up between SSH sessions. macOS uses Colima instead.

### What Ubuntu does not get

No casks or GUI apps, and no `platform = "macos"` tools from `tools.nix`: `thefuck`, `echidna`, `solc-select`, `tenderly`, `postgresql`, `libpq`, `colima`, `zola`.

Fast-moving `platform = "all"` tools have no Nix path here: `home.nix`'s `installNativeTools` activation script installs each from its `nativeInstallUrl`, `nativeInstallNpmPackage` or `nativeInstallUvTool`, skipping any already in `~/.local/bin` (looked up by `nativeInstallBinName` where the launcher name differs). It exports `~/.local/bin`, `CODEX_NON_INTERACTIVE=1` and `NPM_CONFIG_PREFIX=$HOME/.local`, so no installer prompts or rewrites a shell rc.

`NPM_CONFIG_PREFIX` is *also* in `home.sessionVariables` (Linux only), so interactive shells resolve `npm root -g` to `~/.local/lib/node_modules`, not the read-only Nix store. Keep both in sync: the activation script never sources `hm-session-vars.sh`. `pkgs.nodejs` is in `home.packages` on Linux because the npm launchers need `node` at runtime.

## Make it yours

Review these before you run `bootstrap.sh`:

- **Username**: nothing to change, unless you build for an account other than the one you run it from: then set `DOTFILES_USER` in `.env`.
- **Host label**: change the single `hostLabel = "mac";` line in `flake.nix`.
- **CPU architecture**: on macOS set `hostPlatform` in `configuration.nix`; on Ubuntu the scripts map `uname -m` for you.

### Setup profile

`bootstrap.sh` and `rebuild.sh` refuse to run until `DOTFILES_SETUP` in `.env` is one of:

- `personal` - `scope = "personal"` formulae and GUI casks on macOS (Slack, Discord, Notion, Figma, ...) on top of the dev tooling, plus the full TeX Live scheme.
- `basic` - dev tooling only, for a server: no personal formulae or casks, minimal TeX Live (`pdflatex` only).

`BLOCKCHAIN_DEV=true` there adds the `scope = "blockchain"` tools (foundry, echidna, solc-select, tenderly) to either profile; it defaults to `false`.

`.env` is gitignored: a committed one would push the choice onto every machine.

Nix evaluates the repo as a git tree and never sees an untracked file, so each profile is a flake output: `flake.nix` builds every combination (`mac`, `mac-basic`, `mac-blockchain`, `mac-basic-blockchain`, and the same suffixes on `<user>@<system>`), and `setup-env.sh` turns `.env` into the suffix or refuses. `tests/setup-env.test.sh` covers the refusals and that every suffix names a real output.

To switch profiles, edit `.env` and run `./rebuild.sh`. On macOS, `personal` -> `basic` uninstalls the personal casks (see "Homebrew cleanup").

### Username

`DOTFILES_USER` is in the same `.env`. Blank means the login user (`id -un`); set it to build for a different account.

There cannot be an output per username, so `flake.nix` reads `builtins.getEnv "DOTFILES_USER"`, and `bootstrap.sh`/`rebuild.sh` export it and pass `--impure`. Without `--impure` (`nix flake check`, CI) it is the placeholder `dotfiles-user-not-set`, so a switch that forgot the flag builds an obviously wrong home rather than the wrong person's account.

### Local and private files

**Private shell values:** copy `home/.config/zsh/private-env.zsh.example` to `home/.config/zsh/private-env.zsh` (gitignored) and fill it in. `HETZNER_HOST` there, for example, enables the `hetzner` alias.

**SSH config:** `~/.ssh/config` stays local so Colima and other tools can rewrite it. `home.nix` symlinks two fragments into `~/.ssh/` and on every rebuild prepends any missing `Include` line for them, touching nothing else (the first switch creates the file):

- `~/.ssh/dotfiles.config.public` - general defaults, from the committed `home/.ssh/dotfiles.config.public.darwin` or `.linux`.
- `~/.ssh/dotfiles.config.private` - your per-host entries: copy `home/.ssh/dotfiles.config.private.example` to `home/.ssh/dotfiles.config.private` (gitignored).

If you used the older `home/.ssh/config.private`, copy its entries across by hand.

**Split DNS (macOS):** to resolve a domain through a specific nameserver, e.g. a server's tailnet-only names with Tailscale's "Use Tailscale DNS settings" off, copy `split-dns.private.example` to `split-dns.private` and add `<domain> <nameserver>` lines. Each rebuild syncs them to `/etc/resolver/<domain>` (subdomains included), removing ones you deleted and leaving files `split-dns.sh` did not write.

**SSH with MFA:** `ssh-mfa HOST [cmd...]` runs a command (or opens a shell) on a password + TOTP host without prompting, logging in with `~/.config/ssh-mfa/<ssh user>/password` and `totp` (the base32 TOTP secret) if the shared connection is down. Keep both files `chmod 600` and outside this repo. The host needs `ControlMaster`/`ControlPath` in `dotfiles.config.private` (see the example), and one `ssh HOST` by hand first to accept its host key. For a program that opens its own ssh connections, such as `herdr --remote`, use `ssh-mfa --exec HOST prog...`.

**Persistent ssh-agent (Linux only):** home-manager's `services.ssh-agent` is a `systemd --user` unit that sets `SSH_AUTH_SOCK` only in shells home-manager manages, which is why `bootstrap.sh` changes your login shell. Lingering keeps the agent and its keys alive after the SSH session closes, so with `AddKeysToAgent yes` you enter a passphrase once per boot. macOS has launchd and the Keychain.

**Git identity:** deliberately not set, so git stops your first commit and asks for it. To manage it declaratively, add to `home.nix`:

```nix
programs.git = {
  enable = true;
  settings.user = {
    name = "Your Name";
    email = "you@example.com";
  };
};
```

### Backups

`home.nix` runs [borgmatic](https://torsion.org/borgmatic/) daily (on macOS a launchd agent that checks hourly and at login, so a day the Mac was shut down catches up on next boot; a low-priority `systemd --user` timer on Linux) into a Hetzner Storage Box, one borg repo per platform (`borg/mac`, `borg/linux`). macOS backs up an allowlist (`code`, `Documents`, `Desktop`, `Downloads`, `Pictures`, ...); Linux backs up all of `$HOME` minus caches and rootless Docker data. Both skip `node_modules`, `.venv`, `CACHEDIR.TAG` dirs (cargo `target/`) and any dir holding a `.nobackup` file. On Linux a hook puts one in the `evaluations/` of every finished ri-reproducibility run. Without the setup below the job just fails each day.

One-time setup per machine:

1. In the Hetzner Console, enable SSH support and External Reachability on the Storage Box.
2. `ssh-keygen -t ed25519 -N '' -f ~/.ssh/storagebox`, then add a `storagebox` host to `dotfiles.config.private` (see the example) and install the key: `ssh -p 23 uXXXXXX@uXXXXXX.your-storagebox.de install-ssh-key < ~/.ssh/storagebox.pub`.
3. `mkdir -p ~/.config/borg && openssl rand -base64 32 > ~/.config/borg/passphrase && chmod 600 ~/.config/borg/passphrase`. Save the passphrase in a password manager: without it the backups are unreadable.
4. Rebuild, then `ssh storagebox mkdir -p borg && borgmatic repo-create --encryption repokey-blake2` and `borg key export ssh://storagebox/./borg/<mac|linux> > key.txt` (keep it with the passphrase).
5. On macOS, grant the `borgmatic` LaunchAgent Full Disk Access if `~/Library/Logs/borgmatic/launchd-stderr.log` shows `Operation not permitted`.

`borgmatic list`, `borgmatic info` and `borgmatic extract --archive latest --path <path>` inspect and restore. On Linux, `journalctl --user -u borgmatic` has the logs.

### Warnings

**Homebrew cleanup:** `homebrew.onActivation.cleanup = "zap"` in `configuration.nix`: every macOS switch uninstalls any package or cask not selected from `tools.nix`, including ones you had before. Add what you want to keep before your first run.

**Existing Homebrew install:** `nix-homebrew.autoMigrate = true` migrates a non-Nix `/opt/homebrew` in place, keeping taps and packages, but the `zap` cleanup still applies.

**Existing dotfiles:** files like `~/.zshrc` or `~/.claude/settings.json` are moved to `<name>.before-home-manager` rather than blocking activation.

**Agent policy:** `home/AGENTS.md` is my personal agent policy, installed for Claude, Codex, and opencode. Edit or delete it if you don't want it.

**High-agency aliases:** `cc`, `co`, and `ag` in `home.nix` are `claude --dangerously-skip-permissions`, `codex -s workspace-write -a never`, and `cursor-agent --force --trust --approve-mcps --sandbox disabled`. Know what they do before you use them.

### Package metadata

`tools.nix` is the single source of truth for every CLI tool and GUI app:

| Property       | Question                                          | Values                     |
| -------------- | ------------------------------------------------- | -------------------------- |
| `scope`        | Do I need this on a minimal dev machine?          | `basic` / `personal` / `blockchain` |
| `platform`     | Where does this tool make sense?                  | `all` / `macos` / `ubuntu` |
| `updatePolicy` | Do I want the latest upstream version quickly?    | `stable` / `fast`          |
| `isCask`       | If installed through Homebrew, is it a cask?      | `true` / omitted           |
| `hasHomebrew`  | Does this tool have a real Homebrew formula/cask? | `true` (default) / `false` |

Optional overrides:

| Field                     | Purpose                                                    |
| ------------------------- | ---------------------------------------------------------- |
| `brewName` / `nixName`    | Package name differs from the entry `name`                 |
| `nativeInstallUrl`        | Non-interactive installer script for a `useNative` tool    |
| `nativeInstallNpmPackage` | Same idea, for a tool distributed only as an npm package   |
| `nativeInstallUvTool`     | Same idea, for a PyPI CLI installed with `uv tool install` |
| `nativeInstallBinName`    | Launcher name the "already installed" skip-check looks for |
| `openAtLogin`             | macOS app name (`/Applications/<name>.app`) added to Login Items on rebuild |
| `masId`                   | Mac App Store app: never installed by a rebuild, install it from the App Store by hand |

Each `tools.nix` entry comments why it is wired as it is. If you don't use a tool, delete its entry; for `herdr`, also the `installHerdrAgentIntegrations` block in `home.nix`.

`tool-selection.nix` turns that table into selections for `configuration.nix` (macOS) and `home.nix` (both platforms). First, whether the tool exists on this machine:

```text
scope:
  basic setup         -> only scope=basic
  personal setup      -> basic + personal
  BLOCKCHAIN_DEV=true -> also scope=blockchain

platform:
  platform=all             -> any OS
  platform=currentPlatform -> this OS
  anything else            -> skip
```

Then the installer, by `currentPlatform`:

```text
macOS:
  stable + all              -> Nix
  fast + all + hasHomebrew  -> Homebrew
  fast + all + !hasHomebrew -> native installer
  macos-only                -> Homebrew

Ubuntu:
  stable + all     -> Nix
  fast + all       -> native installer
  stable + ubuntu  -> Nix
  fast + ubuntu    -> native installer
```

A native installer only actually runs for tools that set `nativeInstallUrl`, `nativeInstallNpmPackage`, or `nativeInstallUvTool`.

Installer selection depends on `currentPlatform`, never on a tool's fields alone, except that `hasHomebrew = false` sends a tool with no formula to the native installer on macOS too. `isCask` only picks `homebrew.casks` over `homebrew.brews`.

`configuration.nix` hardcodes `currentPlatform` as `"macos"`; each Ubuntu output derives it from `pkgs.stdenv.isDarwin`. The scope toggles, `usePersonalSetup` and `blockchainDev`, come from `.env`.

## Repo tour

- `flake.nix` - the entry point: `darwinConfigurations.mac` (nix-darwin, home-manager, nix-homebrew) and the Linux `homeConfigurations."<user>@<system>"` (standalone home-manager), each built once per setup profile and `BLOCKCHAIN_DEV` value.
- `.env.example` / `setup-env.sh` - the per-machine setup profile and the suffix it maps to.
- `configuration.nix` - macOS system-level config: system defaults, Homebrew, macOS package selection.
- `tools.nix` - the per-tool metadata table.
- `tool-selection.nix` - the shared predicates that turn `tools.nix` into concrete installers for one `currentPlatform`.
- `home.nix` - user-level config for both platforms: shell, packages, prompt, symlinks. Platform-specific bits branch on `pkgs.stdenv.isDarwin`.
- `rebuild.sh` - re-applies the config after the first switch.
- `home/` - the config files that get symlinked into place.
- `agent-capabilities.toml` / `agent-capabilities.sh` - declares and syncs agent skills and plugins.

## How the symlinks work

`home.nix` uses `mkOutOfStoreSymlink` to point paths like `~/.config/nvim` straight at the files under `home/`, so editing them there edits your live config.
Run `./rebuild.sh` only when you change something that isn't a symlinked file, like a package list or a system default.

## Agent capabilities (skills, plugins)

`agent-capabilities.toml` declares the skills and Claude Code plugins this setup expects across Codex, Claude Code, and opencode. Each ecosystem's own mechanism installs them; runtime, cache and plugin internals are never touched:

- **Skills** (`kind = "skill"`) install through the [`skills` CLI](https://skills.sh). `source = "owner/repo"` is a package spec; `source = "local"` marks a skill with no reproducible remote source, always reported as `manual-action-required`.
- **Claude Code plugins** (`kind = "plugin"`) install through `claude plugin marketplace add` then `claude plugin install <name>@<marketplace>`. Codex has equivalent commands but nothing seeded.
- **opencode** reads `~/.claude/skills` and `~/.agents/skills` and has no plugin marketplace, so its target is satisfied once the Codex or Claude Code copy is in place.

Manifest fields: `name`, `kind`, `source`, `targets` (subset of `codex`/`claude`/`opencode`), and `id` (plugin only).

```sh
./agent-capabilities.sh check              # honest drift report (read-only)
./agent-capabilities.sh check --json       # machine-readable
./agent-capabilities.sh sync               # idempotent install, refuses local edits without --force
./agent-capabilities.sh sync --dry-run     # show what sync would do, run nothing
./agent-capabilities.sh sync --force       # overwrite local edits / adopt pre-existing directories
```

`check` reports, per target and kind: installed, declared-but-missing, installed-but-undeclared, stale lock entries, and manual-action-required. `sync` is safe to rerun: without `--force` it reports, never overwrites, a directory it did not sync or whose content changed since.

To add a skill or plugin, add a `[[capability]]` entry and run `./agent-capabilities.sh sync`. On a new machine, run it after `./rebuild.sh`.

## Notes

Neovim runs [LazyVim](https://www.lazyvim.org/) nearly stock: `home/.config/nvim` is its starter plus `lua/config/options.lua`, `lua/config/keymaps.lua`, and a few plugin specs in `lua/plugins/`. The first launch clones plugins from GitHub and `mason` installs the language servers on the first non-headless one; both need network, and `:Lazy` / `:Mason` show progress and retry.

Languages are LazyVim extras, listed in `home/.config/nvim/lazyvim.json` and toggled with `:LazyExtras`: TypeScript, Python, Rust, Nix, Markdown, JSON, YAML, TOML, Git, Docker. Lua is core.

Some of `tools.nix` is there for mason. It builds `nil`, the Nix server, from source with `cargo`, hence the Rust toolchain. It never installs `statix`, the Nix linter, or `rust-analyzer`. Ubuntu also gets Nix's `python3`, because mason needs a venv for PyPI packages and Ubuntu's system interpreter ships without `ensurepip`; on macOS it would shadow the working one from the Xcode Command Line Tools.

Formatting is on demand (`<leader>cf`), never on save: `vim.g.autoformat = false` in `lua/config/options.lua`. With LazyVim's default, a one-character edit to `home.nix` or any `.lua` file here would come back rewritten by `nixfmt` or `stylua`. `<leader>uf` and `<leader>uF` toggle it per buffer or globally. `tests/nvim-conform.test.sh` guards this.

Linting stays automatic for nix, dockerfile and fish. `lua/plugins/lint.lua` turns it off for Markdown, since `markdownlint-cli2` mostly argues about list indentation; `<leader>cL` runs it on request.

AI chat is LazyVim's `ai.avante` extra (`<leader>a`), defaulting to the `claude-code` ACP provider; `<leader>ap` switches to `codex`. Both use ACP adapters (`claude-agent-acp`, `codex-acp` in `tools.nix`) on the `claude` and `codex` CLI logins, so your subscriptions, not API keys. Log in to each CLI once first.

The colorscheme is `rose-pine-moon`, matching `wezterm.lua`, transparent so the terminal's background shows through. `<leader>uC` previews others live.

## License

This repo is licensed under MIT No Attribution.
See `LICENSE`.
