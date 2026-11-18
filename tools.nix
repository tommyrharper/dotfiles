# Single source of truth for CLI/GUI tool metadata, shared by macOS
# (Homebrew + Nix) and Ubuntu (Nix + native installers).
#
# Field reference and selection-logic docs: README.md ("Package metadata").
# Selection logic that reads this table lives in ./tool-selection.nix,
# consumed by configuration.nix (macOS) and home.nix (Ubuntu).
[
  # Fast-moving CLI agents wanted on every machine - track upstream closely,
  # so Homebrew rather than a pinned nixpkgs version.
  # nativeInstallUrl: each of these ships an official installer script that is
  # non-interactive and checksum-/registry-verified when no /dev/tty is
  # attached (confirmed by running each live in a clean Ubuntu 22.04
  # container - see tool-selection.nix's nativeInstallUrl helper and
  # home.nix's installNativeTools activation script for how CODEX_NON_INTERACTIVE,
  # NPM_CONFIG_PREFIX, and the pre-populated ~/.local/bin PATH keep all of
  # these out of shell-rc-mutation branches):
  # - claude-code: claude.ai/install.sh drops straight to ~/.local/bin/claude
  #   with no prompts and no rc edits, tty or not.
  # - codex: chatgpt.com/codex/install.sh only rewrites a shell profile when
  #   its target bin dir isn't already on $PATH; CODEX_NON_INTERACTIVE=1 also
  #   skips its "start now?"/uninstall-conflict prompts.
  # - cursor-agent: cursor.com/install drops the `agent` launcher into
  #   ~/.local/bin and relies on that directory being on PATH, which this
  #   activation script already guarantees.
  # - pi-coding-agent: pi.dev/install.sh only prompts to install Node.js
  #   itself when Node isn't already on $PATH; with pkgs.nodejs present it
  #   detects no tty and proceeds via plain `npm install -g`.
  # nativeInstallBinName: the launcher binary these two installers actually
  # produce in ~/.local/bin differs from the tools.nix entry name (upstream
  # naming, not ours) - home.nix's "already installed" skip check needs the
  # real binary name or it would re-run the installer on every rebuild.
  { name = "claude-code"; scope = "basic"; platform = "all"; updatePolicy = "fast"; isCask = true; nativeInstallUrl = "https://claude.ai/install.sh"; nativeInstallBinName = "claude"; }
  { name = "codex"; scope = "basic"; platform = "all"; updatePolicy = "fast"; isCask = true; nativeInstallUrl = "https://chatgpt.com/codex/install.sh"; }
  { name = "cursor-agent"; scope = "basic"; platform = "all"; updatePolicy = "fast"; isCask = true; brewName = "cursor-cli"; nativeInstallUrl = "https://cursor.com/install"; nativeInstallBinName = "agent"; }
  { name = "herdr"; scope = "basic"; platform = "all"; updatePolicy = "fast"; nativeInstallUrl = "https://herdr.dev/install.sh"; }
  # skills has no install.sh upstream at all - just the npm package of the
  # same name - so it uses nativeInstallNpmPackage instead of nativeInstallUrl.
  { name = "skills"; scope = "basic"; platform = "all"; updatePolicy = "fast"; nativeInstallNpmPackage = "skills"; }
  { name = "pi-coding-agent"; scope = "basic"; platform = "all"; updatePolicy = "fast"; nativeInstallUrl = "https://pi.dev/install.sh"; nativeInstallBinName = "pi"; }
  # gnhf's homebrew-core formula depends on node like the others above (via
  # Homebrew's own dependency resolution); its own npm package of the same
  # name (bin: gnhf) covers Ubuntu the same way skills does.
  { name = "gnhf"; scope = "basic"; platform = "all"; updatePolicy = "fast"; nativeInstallNpmPackage = "gnhf"; }
  # opencode's homebrew-core formula depends on node and ripgrep, resolved by
  # Homebrew itself on macOS; its own install.sh installs to a fixed
  # $HOME/.opencode/bin with no PATH-override env var, so it doesn't fit this
  # loop's ~/.local/bin convention. Its npm package (opencode-ai, bin:
  # opencode) covers Ubuntu the same way skills/gnhf do instead.
  { name = "opencode"; scope = "basic"; platform = "all"; updatePolicy = "fast"; nativeInstallNpmPackage = "opencode-ai"; }
  # no-mistakes has neither a Homebrew formula (`brew info no-mistakes` ->
  # "No available formula", and the kunchenguid/homebrew-no-mistakes tap
  # doesn't exist) nor an npm package - its only fresh-machine install path
  # is its own install.sh. hasHomebrew = false tells tool-selection.nix's
  # useHomebrew/useNative to route it through the native installer on macOS
  # too, not just Ubuntu - the first platform=all/fast tool that needs that
  # (see home.nix's installNativeTools, which now runs on both platforms).
  { name = "no-mistakes"; scope = "basic"; platform = "all"; updatePolicy = "fast"; nativeInstallUrl = "https://raw.githubusercontent.com/kunchenguid/no-mistakes/main/docs/install.sh"; hasHomebrew = false; }
  # treehouse (git worktree pool manager) does have a real homebrew-core
  # formula (`brew info treehouse` -> homebrew/core, "Manage worktrees
  # without managing worktrees", homepage github.com/kunchenguid/treehouse),
  # so it keeps the default hasHomebrew = true and stays Homebrew-managed on
  # macOS like the rest of this group. Ubuntu uses its own install.sh, which
  # drops a single static Go binary into ~/.local/bin whenever that directory
  # is already on $PATH (installNativeTools exports it before running the
  # script) and never edits a shell rc file. Not nativeInstallNpmPackage: the
  # npm package named "treehouse" is an unrelated React state library, not
  # this tool. Not a plain nixName entry either - nixpkgs has no treehouse
  # attribute (verified with builtins.hasAttr against this flake's nixpkgs).
  # Not csd3: its prebuilt binary needs glibc 2.34; CSD3's Rocky 8 has 2.28.
  { name = "treehouse"; scope = "basic"; platform = [ "macos" "ubuntu" ]; updatePolicy = "fast"; nativeInstallUrl = "https://kunchenguid.github.io/treehouse/install.sh"; }
  { name = "claude-agent-acp"; scope = "basic"; platform = "all"; updatePolicy = "fast"; nativeInstallNpmPackage = "@agentclientprotocol/claude-agent-acp"; hasHomebrew = false; }
  { name = "codex-acp"; scope = "basic"; platform = "all"; updatePolicy = "fast"; nativeInstallNpmPackage = "@agentclientprotocol/codex-acp"; }
  { name = "spec-kit"; scope = "basic"; platform = "all"; updatePolicy = "fast"; nativeInstallUvTool = "specify-cli"; nativeInstallBinName = "specify"; hasHomebrew = false; }

  # Stable CLI dev tooling wanted on every machine, personal or not.
  { name = "btop"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  { name = "mosh"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  { name = "bzip2"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  { name = "gh"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  { name = "gnu-tar"; scope = "basic"; platform = "all"; updatePolicy = "stable"; nixName = "gnutar"; }
  { name = "tree"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  { name = "wget"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  { name = "cmake"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  # Python project runner. platform = "all" + updatePolicy = "stable" means
  # useNix picks it on both targets: home.packages on Ubuntu,
  # environment.systemPackages on macOS (never Homebrew - useHomebrew only
  # claims macOS-specific or fast-moving tools).
  { name = "uv"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  { name = "go"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  # The formatter nvim's conform.nvim shells out to; LazyVim names it but never
  # installs it, and nothing else formats markdown. Nix's `prettier` bundles its
  # own node, so it does not depend on the npm-backed toolchain above.
  { name = "prettier"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  # Rust. `cargo` is load-bearing beyond building Rust: nvim's `nil` and
  # `statix` (the Nix language server and linter) are mason packages that build
  # from source with cargo, so dropping this breaks Nix support in nvim.
  # Nothing installs `rust-analyzer` for us either - LazyVim's lang.rust extra
  # only mason-installs the debugger.
  { name = "rustc"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  { name = "cargo"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  { name = "clippy"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  { name = "rustfmt"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  { name = "rust-analyzer"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  # nvim's Nix linter. LazyVim's lang.nix wires statix into nvim-lint but never
  # adds it to mason's ensure_installed - unlike its docker and markdown extras,
  # which do install theirs - so nothing fetches it and nvim-lint reports
  # "error running statix" on every .nix buffer. nixpkgs has it prebuilt.
  { name = "statix"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  # CSD3: nvim's `nil` from here, not mason's cargo build (a login node's CPU
  # watchdog kills it, and mason's dir is per node there). See plugins/nix.lua.
  { name = "nil"; scope = "basic"; platform = [ "csd3" ]; updatePolicy = "stable"; }

  # Blockchain dev tools, installed only when .env has BLOCKCHAIN_DEV=true.
  # foundry is one derivation, four binaries: forge, cast, anvil, chisel.
  { name = "foundry"; scope = "blockchain"; platform = "all"; updatePolicy = "stable"; }
  { name = "echidna"; scope = "blockchain"; platform = "macos"; updatePolicy = "stable"; }
  { name = "solc-select"; scope = "blockchain"; platform = "macos"; updatePolicy = "stable"; }
  { name = "tenderly"; scope = "blockchain"; platform = "macos"; updatePolicy = "fast"; brewName = "tenderly/tenderly/tenderly"; }

  # Stable CLI tooling only personal machines need, but not OS-specific.
  { name = "ffmpeg"; scope = "personal"; platform = "all"; updatePolicy = "stable"; }
  { name = "yt-dlp"; scope = "personal"; platform = "all"; updatePolicy = "stable"; }
  { name = "lcov"; scope = "personal"; platform = "all"; updatePolicy = "stable"; }
  { name = "tdf"; scope = "personal"; platform = "all"; updatePolicy = "stable"; }
  # nixpkgs ships this under the "libusb1" attribute.
  { name = "libusb"; scope = "personal"; platform = "all"; updatePolicy = "stable"; nixName = "libusb1"; }

  # Ubuntu-only build toolchain: nvim-treesitter (main) shells out to `cc`,
  # `make`, and `pkg-config` to compile parsers from source. macOS already
  # has these via Xcode Command Line Tools, so this stays Linux-only.
  { name = "gcc"; scope = "basic"; platform = "ubuntu"; updatePolicy = "stable"; }
  { name = "gnumake"; scope = "basic"; platform = "ubuntu"; updatePolicy = "stable"; }
  { name = "pkg-config"; scope = "basic"; platform = "ubuntu"; updatePolicy = "stable"; }
  # Same convention, same reason: mason installs its PyPI-backed packages into
  # a venv, and Ubuntu's system python3 ships without ensurepip, so
  # `python3 -m venv` fails outright there. macOS gets a working python3 from
  # the Xcode Command Line Tools, so adding one here would only shadow it -
  # environment.systemPackages precedes /usr/bin in the macOS PATH.
  { name = "python3"; scope = "basic"; platform = "ubuntu"; updatePolicy = "stable"; }

  # Not csd3: headless-browser screenshot tooling, a large GUI closure on NFS.
  { name = "chromium"; scope = "basic"; platform = [ "ubuntu" ]; updatePolicy = "stable"; }
  { name = "imagemagick"; scope = "basic"; platform = [ "ubuntu" ]; updatePolicy = "stable"; }

  # macOS-specific CLI toolchains for this personal Mac (no meaningful
  # Ubuntu equivalent through this same package name/manager).
  { name = "thefuck"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; }
  { name = "postgresql"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; brewName = "postgresql@15"; }
  { name = "libpq"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; }
  { name = "colima"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; }
  { name = "zola"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; }

  # macOS GUI apps for this personal Mac only, installed as Homebrew casks.
  { name = "wezterm"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; }
  { name = "opensuperwhisper"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; }
  { name = "slack"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; }
  { name = "discord"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; }
  { name = "notion"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; }
  { name = "figma"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; }
  { name = "altair-graphql-client"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; }
  { name = "mongodb-compass"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; }
  { name = "todoist-app"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; }
  { name = "anki"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; }
  { name = "zoom"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; }
  # PDF reader/annotator (skim-app.sourceforge.io). The `skim` cask is the
  # GUI app; the unrelated `sk` fuzzy finder also calls itself skim, but that
  # one is a Homebrew formula named `sk`, so there is no collision here.
  { name = "skim"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; }
]
