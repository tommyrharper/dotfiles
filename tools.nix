# Every managed CLI tool and GUI app, for macOS and Ubuntu. Fields: README.md
# ("Package metadata"); read by ./tool-selection.nix.
[
  # Fast-moving CLI agents wanted on every machine: Homebrew, not pinned nixpkgs.
  # nativeInstallUrl installers run without a tty and edit no shell rc while
  # ~/.local/bin is on PATH (home.nix's installNativeTools ensures it;
  # CODEX_NON_INTERACTIVE=1 skips codex's prompts).
  # nativeInstallBinName: the binary the installer makes, which installNativeTools
  # checks to skip reinstalling on every rebuild.
  { name = "claude-code"; scope = "basic"; platform = "all"; updatePolicy = "fast"; isCask = true; nativeInstallUrl = "https://claude.ai/install.sh"; nativeInstallBinName = "claude"; }
  { name = "codex"; scope = "basic"; platform = "all"; updatePolicy = "fast"; isCask = true; nativeInstallUrl = "https://chatgpt.com/codex/install.sh"; }
  { name = "cursor-agent"; scope = "basic"; platform = "all"; updatePolicy = "fast"; isCask = true; brewName = "cursor-cli"; nativeInstallUrl = "https://cursor.com/install"; nativeInstallBinName = "agent"; }
  { name = "herdr"; scope = "basic"; platform = "all"; updatePolicy = "fast"; nativeInstallUrl = "https://herdr.dev/install.sh"; }
  # npm only, no install.sh
  { name = "skills"; scope = "basic"; platform = "all"; updatePolicy = "fast"; nativeInstallNpmPackage = "skills"; }
  { name = "gnhf"; scope = "basic"; platform = "all"; updatePolicy = "fast"; nativeInstallNpmPackage = "gnhf"; }
  # npm, not its install.sh, which always installs to ~/.opencode/bin
  { name = "opencode"; scope = "basic"; platform = "all"; updatePolicy = "fast"; nativeInstallNpmPackage = "opencode-ai"; }
  # not npm: "treehouse" there is an unrelated React library; not in nixpkgs
  { name = "treehouse"; scope = "basic"; platform = "all"; updatePolicy = "fast"; nativeInstallUrl = "https://kunchenguid.github.io/treehouse/install.sh"; }
  { name = "claude-agent-acp"; scope = "basic"; platform = "all"; updatePolicy = "fast"; nativeInstallNpmPackage = "@agentclientprotocol/claude-agent-acp"; hasHomebrew = false; }
  { name = "codex-acp"; scope = "basic"; platform = "all"; updatePolicy = "fast"; nativeInstallNpmPackage = "@agentclientprotocol/codex-acp"; }
  { name = "spec-kit"; scope = "basic"; platform = "all"; updatePolicy = "fast"; nativeInstallUvTool = "specify-cli"; nativeInstallBinName = "specify"; hasHomebrew = false; }

  # Stable CLI dev tooling wanted on every machine, personal or not.
  { name = "btop"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  { name = "mosh"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  { name = "oath-toolkit"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  { name = "bzip2"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  { name = "gh"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  { name = "gnu-tar"; scope = "basic"; platform = "all"; updatePolicy = "stable"; nixName = "gnutar"; }
  { name = "tree"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  { name = "wget"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  { name = "cmake"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  { name = "uv"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  { name = "go"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  # nvim's markdown formatter: LazyVim names it but never installs it
  { name = "prettier"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  # also for nvim: mason builds `nil` with cargo (AGENTS.md, Neovim)
  { name = "rustc"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  { name = "cargo"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  { name = "clippy"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  { name = "rustfmt"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  { name = "rust-analyzer"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  # nvim's Nix linter, which LazyVim never installs (AGENTS.md, Neovim)
  { name = "statix"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }
  # Claude Code's pyright-lsp plugin (home/.claude/settings.json) needs pyright-langserver on PATH; mason's copy is nvim-only
  { name = "pyright"; scope = "basic"; platform = "all"; updatePolicy = "stable"; }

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
  # mason's venvs: Ubuntu's python3 lacks ensurepip. On macOS it would shadow
  # the Command Line Tools' working one.
  { name = "python3"; scope = "basic"; platform = "ubuntu"; updatePolicy = "stable"; }

  { name = "chromium"; scope = "basic"; platform = "ubuntu"; updatePolicy = "stable"; }
  { name = "imagemagick"; scope = "basic"; platform = "ubuntu"; updatePolicy = "stable"; }

  # macOS-specific CLI toolchains for this personal Mac (no meaningful
  # Ubuntu equivalent through this same package name/manager).
  { name = "thefuck"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; }
  { name = "postgresql"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; brewName = "postgresql@15"; }
  { name = "libpq"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; }
  { name = "colima"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; }
  { name = "zola"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; }

  # macOS GUI apps for this personal Mac only, installed as Homebrew casks.
  { name = "wezterm"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; }
  { name = "opensuperwhisper"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; openAtLogin = "OpenSuperWhisper"; }
  { name = "clipy"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; openAtLogin = "Clipy"; }

  # Mac App Store apps. List every one to keep: rebuilds uninstall the rest (AGENTS.md, masApps).
  # Bitwarden from here, not the cask: the App Store build is sandboxed.
  { name = "bitwarden"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; masId = 1352778147; openAtLogin = "Bitwarden"; }
  { name = "keynote"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; masId = 409183694; }
  { name = "pages"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; masId = 409201541; }
  { name = "numbers"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; masId = 409203825; }
  { name = "goodnotes"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; masId = 1444383602; }
  { name = "notability"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; masId = 360593530; }
  { name = "microsoft-outlook"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; masId = 985367838; }
  { name = "whatsapp"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; masId = 310633997; }
  { name = "todoist"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; masId = 585829637; }
  # the standalone app; the `tailscale` formula is only the CLI and daemon
  { name = "tailscale-app"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; openAtLogin = "Tailscale"; }
  { name = "slack"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; }
  { name = "discord"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; }
  { name = "notion"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; }
  { name = "figma"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; }
  { name = "altair-graphql-client"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; }
  { name = "mongodb-compass"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; }
  { name = "anki"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; }
  { name = "zoom"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; }
  # the PDF reader, not the `sk` fuzzy finder that also calls itself skim
  { name = "skim"; scope = "personal"; platform = "macos"; updatePolicy = "stable"; isCask = true; }
]
