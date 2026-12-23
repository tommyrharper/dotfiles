{ config, pkgs, lib, user, usePersonalSetup, blockchainDev, ... }:

let
  dotfiles = "${config.home.homeDirectory}/.dotfiles";

  # From pkgs.stdenv so each flake output (nix-darwin vs standalone Ubuntu) gets its own.
  isDarwin = pkgs.stdenv.hostPlatform.isDarwin;
  osLabel = if isDarwin then "macOS" else "Linux";

  # "macos" matches configuration.nix's hardcoded value, so this is a no-op on Darwin.
  currentPlatform = if isDarwin then "macos" else "ubuntu";
  sel = import ./tool-selection.nix { inherit lib usePersonalSetup blockchainDev currentPlatform; };
  # Ubuntu's Nix tools; macOS gets them from configuration.nix's environment.systemPackages.
  linuxNixTools = map (t: pkgs.${sel.nixName t}) sel.nixTools;
in

{
  home.username = user;
  home.homeDirectory = if isDarwin then "/Users/${user}" else "/home/${user}";
  home.stateVersion = "24.11";
  programs.home-manager.enable = !isDarwin;
  home.packages = with pkgs; [
    ripgrep   # fast search
    fd        # fast find
    fzf       # fuzzy finder
    jq        # json on the command line
    lazygit
    neovim
    docker
    docker-compose
    # nvim-treesitter (main) needs the CLI; brew's tree-sitter is library-only
    tree-sitter
    nerd-fonts.hack
    # LaTeX: full scheme (MacTeX parity) on personal machines, minimal elsewhere.
    (if usePersonalSetup then texliveFull else texliveBasic)
  ] ++ lib.optionals (!isDarwin) linuxNixTools
    # npm launchers in ~/.local/bin shebang into `node` (Homebrew covers it on
    # macOS); codex's installer needs `tar -xzf`, which a minimal Ubuntu lacks.
    ++ lib.optionals (!isDarwin) [ nodejs gnutar gzip ];
  # tools.nix entries with a native installer, skipped once their binary is
  # there. On macOS only those with hasHomebrew = false (tool-selection.nix).
  home.activation.installNativeTools =
    lib.hm.dag.entryAfter [ "writeBoundary" ] (lib.concatMapStrings (t: ''
      if [ ! -x "$HOME/.local/bin/${sel.nativeInstallBinName t}" ]; then
        if [ -n "''${DRY_RUN_CMD:-}" ]; then
          ${if t.nativeInstallUrl or null != null then
            ''echo "Would install ${t.name} via ${t.nativeInstallUrl}"''
          else if t.nativeInstallNpmPackage or null != null then
            ''echo "Would install ${t.name} via npm install -g ${t.nativeInstallNpmPackage}"''
          else
            ''echo "Would install ${t.name} via uv tool install ${t.nativeInstallUvTool}"''
          }
        else
          (
            # Exported so piped install.sh sees it; ~/.local/bin on PATH stops codex editing a shell rc.
            export PATH="${pkgs.curl}/bin:${pkgs.coreutils}/bin:${pkgs.gawk}/bin:${pkgs.gnugrep}/bin:${pkgs.gnused}/bin:${pkgs.gnutar}/bin:${pkgs.gzip}/bin:${pkgs.nodejs}/bin:$HOME/.local/bin:$PATH"
            # npm's own prefix is the read-only /nix/store. Same value as
            # home.sessionVariables, which activation never sources: keep in sync.
            export CODEX_NON_INTERACTIVE=1
            export NPM_CONFIG_PREFIX="$HOME/.local"
            # treehouse's install.sh falls back to `sudo mv` when the dir is missing
            mkdir -p "$HOME/.local/bin"
            set -o pipefail
            ${if t.nativeInstallUrl or null != null then ''
              ${pkgs.curl}/bin/curl -fsSL ${lib.escapeShellArg t.nativeInstallUrl} | ${pkgs.runtimeShell}
            '' else if t.nativeInstallNpmPackage or null != null then ''
              ${pkgs.nodejs}/bin/npm install -g ${lib.escapeShellArg t.nativeInstallNpmPackage}
            '' else ''
              # Pin uv's tool bin dir whatever XDG vars activation carries, so the skip-check
              # and home.sessionPath find it.
              UV_TOOL_BIN_DIR="$HOME/.local/bin" ${pkgs.uv}/bin/uv tool install ${lib.escapeShellArg t.nativeInstallUvTool}
            ''}
          # under `set -e` one failed install would skip every later tool
          ) || echo "WARNING: native install of ${t.name} failed (exit $?) - continuing with remaining tools" >&2
        fi
      fi
    '') sel.nativeInstallTools);
  # Makes native-installed binaries in ~/.local/bin reachable.
  home.sessionPath = [ "${config.home.homeDirectory}/.local/bin" ];
  fonts.fontconfig.enable = true;
  # optionalAttrs, not mkIf: a `mkIf false` leaf here stays present-but-null (AGENTS.md).
  home.sessionVariables = {
    EDITOR = "nvim";
    CLICOLOR = "1";
  } // lib.optionalAttrs (!isDarwin) {
    # Rootless dockerd's socket, which the CLI won't find alone. `$(id -u)` expands
    # when hm-session-vars.sh is sourced, so it follows the shell's uid.
    DOCKER_HOST = "unix:///run/user/$(id -u)/docker.sock";
    # installNativeTools' prefix, so shell `npm install -g` works (npm's own is /nix/store).
    NPM_CONFIG_PREFIX = "${config.home.homeDirectory}/.local";
  };

  programs.zsh = {
    enable = true;
    autosuggestion.enable = true;      # ghost text from history
    syntaxHighlighting.enable = true;  # commands turn green when valid
    initContent = ''
      bindkey '^f' autosuggest-accept

      # Option/Alt + Left/Right by word: EDITOR=nvim makes the keymap viins, where Esc-b/Esc-f
      # are unbound. Bound here so every herdr pane gets both terminal encodings.
      bindkey '^[b' backward-word          # Esc-b, what wezterm.lua sends
      bindkey '^[f' forward-word           # Esc-f
      bindkey '^[[1;3D' backward-word      # CSI 1;3D, the modified-arrow form
      bindkey '^[[1;3C' forward-word       # CSI 1;3C

      # Leader+g (Ctrl-G): replace the input line with an AI-generated one, no execution.
      ai-fill-buffer() {
        [[ -z $BUFFER ]] && return
        local sys="Output ONLY the raw zsh command for ${osLabel} that accomplishes the task below. No explanation, no markdown, no code fences, no commentary - just the command, ready to run as-is."
        BUFFER=$(claude -p --tools="" --append-system-prompt "$sys" "$BUFFER" 2>/dev/null | sed -e '/^```/d' -e '/^[[:space:]]*$/d')
        CURSOR=$#BUFFER
      }
      zle -N ai-fill-buffer
      bindkey '^G' ai-fill-buffer

      # Ctrl+Shift+K (CSI-u, wezterm.lua): clear the line without touching the kill ring.
      clear-buffer() { BUFFER=""; }
      zle -N clear-buffer
      bindkey '^[[107;6u' clear-buffer

      # One-shot codex ask: only the answer, except stderr when it fails.
      askcodex() {
        local err ret
        err=$(mktemp)
        codex exec --ephemeral --sandbox read-only "$@" 2>"$err"
        ret=$?
        (( ret )) && cat "$err" >&2
        rm -f "$err"
        return ret
      }

      # `thefuck --alias` costs ~170ms a shell, so it runs on first use.
      # unfunction first, so a missing thefuck cannot recurse into this stub.
      if (( $+commands[thefuck] )); then
        fuck() { unfunction fuck; eval "$(thefuck --alias)"; fuck "$@"; }
      fi

      # Seeing an agent (these vars), gh appends a ~800-byte `gh event listen` hint to
      # pr create/view and `gh api .../pulls/N`, which agents here never use but re-read every turn.
      gh() { AI_AGENT= CLAUDECODE= command gh "$@"; }

      # In herdr, tdf sees the inherited TERM_PROGRAM=WezTerm and sends iTerm2
      # images, which herdr drops (blank pages). Hidden, tdf asks and gets kitty.
      if (( $+commands[tdf] )); then
        tdf() {
          if [[ -n "''${HERDR_ENV:-}" ]]; then
            # env execs tdf from PATH; `command` is not a binary on Linux.
            env -u TERM_PROGRAM tdf "$@"
          else
            command tdf "$@"
          fi
        }
      fi

      private_env="$HOME/.dotfiles/home/.config/zsh/private-env.zsh"
      unset HETZNER_HOST
      if [[ -r "$private_env" ]]; then
        source "$private_env"
      fi
      unset private_env

      if [[ -n "''${HETZNER_HOST:-}" ]]; then
        alias hetzner="ssh ${user}@$HETZNER_HOST"
      fi
    '';
    shellAliases = {
      ".." = "cd ..";
      add = "git add .";
      push = "git push";
      pull = "git pull";
      m = "git switch main";
      cc = "claude --dangerously-skip-permissions";
      co = "codex -s workspace-write -a never";
      # Not `cu`: that is BSD cu(1), the serial dial-out tool, already on PATH.
      ag = "cursor-agent --force --trust --approve-mcps --sandbox disabled";
      gitverify = "ssh-add ${config.home.homeDirectory}/.ssh/id_rsa";

      # One-shot, no tools
      askclaude = ''claude -p --tools=""'';
      askcursor = "cursor-agent -p --mode ask --trust";
      # askcodex is a function in initContent: an alias can't redirect stderr and take args.

      # One-shot, full agent/tool access
      doclaude = "claude -p";
      docodex = "codex exec";

      # Interactive chat, no tools
      chatclaude = ''claude --tools ""'';
      chatcodex = "codex --sandbox read-only --ask-for-approval never";
      chatcursor = "cursor-agent --mode ask";
    } // lib.optionalAttrs isDarwin {
      # macOS-only: pbcopy and pmset have no Linux equivalent wired up.
      cpath = "echo -n `pwd`|pbcopy";
      disablesleep = "sudo pmset -a disablesleep 1";
      enablesleep = "sudo pmset -a disablesleep 0";
      csd3herdr = "ssh-mfa --exec csd3-pinned herdr --remote csd3-pinned";
      csd3herdr2 = "ssh-mfa --exec csd3 herdr --remote csd3";
    };
  };

  programs.zoxide = {
    enable = true;
    options = [ "--cmd" "cd" ];
  };

  programs.git = {
    enable = true;
    settings.user = {
      name = "tommyrharper";
      email = "thomasrobertharper@gmail.com";
    };
    # HTTPS remotes go through the keychain helper inside the Nix store git, whose path
    # changes on every git update, so macOS keeps re-asking for the keychain password.
    settings.url."git@github.com:".insteadOf = "https://github.com/";
  };

  programs.starship = {
    enable = true;
    settings = {
      add_newline = false;
      format = "$directory$git_branch$git_status$cmd_duration$line_break$character";
      character = {
        success_symbol = "[❯](purple)";
        error_symbol = "[❯](red)";
      };
      cmd_duration.format = "[$duration]($style) ";
    };
  };

  # Edit-in-place: the real file stays in my repo, ~/.config just points at it.
  home.file.".config/wezterm".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.config/wezterm";
  home.file.".config/nvim".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.config/nvim";
  home.file.".config/herdr".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.config/herdr";
  home.file.".claude/settings.json".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.claude/settings.json";
  home.file.".local/bin/ssh-mfa".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.local/bin/ssh-mfa";

  home.file.".claude/CLAUDE.md".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/AGENTS.md";
  home.file.".codex/AGENTS.md".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/AGENTS.md";
  home.file.".config/opencode/AGENTS.md".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/AGENTS.md";

  # A minimal Ubuntu server has no ssh-agent for AddKeysToAgent, so the
  # passphrase is asked every time. macOS has launchd + Keychain.
  services.ssh-agent.enable = !isDarwin;

  # Without lingering, logind stops systemd --user (and ssh-agent) when the
  # last SSH session closes. Needs no sudo, takes effect at once, idempotent.
  home.activation.enableSshAgentLinger = lib.hm.dag.entryAfter [ "writeBoundary" ] (
    if isDarwin then
      ""
    else
      ''
        # Absolute: loginctl is the host's systemd, not on activation's curated PATH.
        if [ -x /usr/bin/loginctl ]; then
          ''${DRY_RUN_CMD:-} /usr/bin/loginctl enable-linger "$(id -un)" ||
            echo "WARNING: loginctl enable-linger failed - ssh-agent will not survive across SSH sessions" >&2
        else
          echo "WARNING: /usr/bin/loginctl not found - skipping enable-linger; ssh-agent will not survive across SSH sessions" >&2
        fi
      ''
  );

  # herdr has no declarative integration config, so each rebuild runs the idempotent
  # `herdr integration install` (PATH-added; after installNativeTools). The claude hook
  # lands in tracked settings.json with this machine's home; herdr-claude-hooks.jq
  # rewrites it to $HOME and dedupes.
  home.activation.installHerdrAgentIntegrations = lib.hm.dag.entryAfter [ "writeBoundary" "installNativeTools" ] ''
    export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
    if command -v herdr >/dev/null 2>&1; then
      for target in claude codex; do
        ''${DRY_RUN_CMD:-} herdr integration install "$target" >/dev/null 2>&1 ||
          echo "WARNING: herdr integration install $target failed - continuing" >&2
      done
      settings="$HOME/.claude/settings.json"
      if [ -z "''${DRY_RUN_CMD:-}" ] && [ -f "$settings" ]; then
        (
          tmp=$(${pkgs.coreutils}/bin/mktemp)
          trap '${pkgs.coreutils}/bin/rm -f "$tmp"' EXIT
          ${pkgs.jq}/bin/jq -f ${./herdr-claude-hooks.jq} "$settings" >"$tmp"
          # Redirect, not mv: writes through the symlink into the repo.
          ${pkgs.diffutils}/bin/cmp -s "$tmp" "$settings" || ${pkgs.coreutils}/bin/cat "$tmp" >"$settings"
        ) || echo "WARNING: could not make herdr's Claude hook path portable - continuing" >&2
      fi
    else
      echo "WARNING: herdr not found on PATH - skipping agent integration install" >&2
    fi
  '';

  # Linux-only rootless Docker. Nix can't supply setuid newuidmap, so bootstrap.sh
  # apt-installs `uidmap` (AGENTS.md); without it the unit dies at start. Linger
  # keeps it alive between SSH sessions. macOS uses Colima.
  systemd.user.services.docker = lib.mkIf (!isDarwin) {
    Unit.Description = "Rootless Docker daemon";
    Service = {
      ExecStart = "${pkgs.docker}/bin/dockerd-rootless";
      Restart = "on-failure";
      # Delegated cgroup subtree, needed for any per-container resource limit.
      Delegate = "yes";
      LimitNOFILE = 1048576;
    };
    Install.WantedBy = [ "default.target" ];
  };

  # ~/.ssh/config is not managed (Colima and others rewrite it): these
  # fragments are Included by the activation below (README.md, "SSH config").
  home.file.".ssh/dotfiles.config.public".source =
    config.lib.file.mkOutOfStoreSymlink
      "${dotfiles}/home/.ssh/dotfiles.config.public.${if isDarwin then "darwin" else "linux"}";
  home.file.".ssh/dotfiles.config.private".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.ssh/dotfiles.config.private";

  # Prepended, so these defaults load first and other tools keep appending.
  home.activation.sshIncludeDotfilesFragments = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    ssh_dir="$HOME/.ssh"
    ssh_config="$ssh_dir/config"

    if [ -n "''${DRY_RUN_CMD:-}" ]; then
      $DRY_RUN_CMD mkdir -p $VERBOSE_ARG "$ssh_dir"
      [ -e "$ssh_config" ] || $DRY_RUN_CMD touch $VERBOSE_ARG "$ssh_config"
    else
      mkdir -p $VERBOSE_ARG "$ssh_dir"
      touch $VERBOSE_ARG "$ssh_config"
    fi

    # Reverse order: each prepend goes on top, so private then public leaves public first.
    for include_line in \
      "Include ~/.ssh/dotfiles.config.private" \
      "Include ~/.ssh/dotfiles.config.public"
    do
      if ! [ -f "$ssh_config" ] || ! grep -qxF -- "$include_line" "$ssh_config"; then
        if [ -n "''${DRY_RUN_CMD:-}" ]; then
          $DRY_RUN_CMD prepend "$include_line" "$ssh_config"
          continue
        fi

        tmp="$(mktemp "$ssh_dir/config.XXXXXX")"
        printf '%s\n' "$include_line" > "$tmp"
        cat "$ssh_config" >> "$tmp"
        mv $VERBOSE_ARG "$tmp" "$ssh_config"
      fi
    done
  '';

  # Daily borg backups to a Hetzner Storage Box; per-machine setup in README.md "Backups".
  programs.borgmatic = {
    enable = true;
    backups.home.settings = {
      repositories = [{
        path = "ssh://storagebox/./borg/${if isDarwin then "mac" else "linux"}";
        label = "storagebox";
      }];
      source_directories =
        let home = config.home.homeDirectory; in
        if isDarwin then
          # Allowlist: ~/Library and ~/.foundry alone exceed the box.
          map (d: "${home}/${d}") [ "code" "Documents" "Desktop" "Downloads" "Pictures" "Music" ".ssh" ".claude" ".codex" ]
        else
          [ home ];
      exclude_patterns = [
        "*/node_modules"
        "*/.venv"
        "*/__pycache__"
        "*/.next"
        "*/.direnv"
        "*/.mypy_cache"
        "*/.pytest_cache"
        "*/.DS_Store"
      ] ++ lib.optionals (!isDarwin) (map (d: "${config.home.homeDirectory}/${d}") [
        ".cache"
        ".npm"
        ".cargo"
        ".rustup"
        "go"
        ".apptainer"
        ".nix-defexpr"
        ".local/lib"
        ".local/share/docker"
        ".local/share/nvim"
        ".local/share/uv"
      ]);
      # Skips dirs holding CACHEDIR.TAG (e.g. cargo's target/).
      exclude_caches = true;
      exclude_if_present = [ ".nobackup" ];
      # Finished imaging runs' images can be remade from summary.json; an unfinished run's settings
      # may exist only in evaluations/. Unmarks a run whose summary is gone (resumed) or half-written.
      commands = lib.optionals (!isDarwin) [{
        before = "action";
        when = [ "create" ];
        run = [ "${pkgs.writeShellScript "mark-finished-runs" ''
          for dir in "$HOME"/ri-reproducibility/results/nested-sampling/*/evaluations; do
            [ -d "$dir" ] || continue
            summary="''${dir%/*}/summary.json" mark="$dir/.nobackup"
            if [ ! -e "$summary" ]; then
              rm -f "$mark"
            elif [ ! "$mark" -nt "$summary" ]; then
              if ${lib.getExe pkgs.jq} -e 'has("evaluations")' "$summary" >/dev/null 2>&1; then
                touch "$mark"
              else
                rm -f "$mark"
              fi
            fi
          done
          exit 0
        ''}" ];
      }];
      one_file_system = true;
      # Skip dirs only rootless containers' subuids can read, instead of failing the run.
      borg_exit_codes = [{ code = 105; treat_as = "warning"; }];
      compression = "auto,zstd";
      # Commit progress every 5 min so an interrupted run (sleep, network) keeps its upload.
      checkpoint_interval = 300;
      remote_path = "borg-1.4";
      # Not the Nix openssh borg's wrapper puts first on PATH: it rejects the
      # group-writable ~/.ssh fragments, and on macOS `UseKeychain`.
      ssh_command = "/usr/bin/ssh -o BatchMode=yes";
      encryption_passcommand = "cat ${config.xdg.configHome}/borg/passphrase";
      keep_daily = 7;
      keep_weekly = 4;
      keep_monthly = 6;
      checks = [
        { name = "repository"; frequency = "2 weeks"; }
        { name = "archives"; frequency = "2 weeks"; }
      ];
    };
  };
  # The upstream service always defines systemd units, so macOS gets its own agent.
  services.borgmatic = {
    enable = !isDarwin;
    frequency = "daily";
  };
  # Upstream wraps this in systemd-inhibit, which polkit denies a headless
  # user; --list would also log every file.
  systemd.user.services.borgmatic = lib.mkIf (!isDarwin) {
    Service.ExecStart = lib.mkForce "${lib.getExe config.programs.borgmatic.package} --stats --verbosity -1 --syslog-verbosity 1";
  };
  # Weekly, Linux only: the upstream launchd agent passes `options` as one argv.
  # Deleting generations older than 14 days also drops old home-manager ones.
  nix.gc = lib.mkIf (!isDarwin) {
    automatic = true;
    options = "--delete-older-than 14d";
  };
  launchd.agents.borgmatic = lib.mkIf isDarwin {
    enable = true;
    config = {
      # launchd replays a missed StartCalendarInterval after sleep, not shutdown: tick hourly
      # and at login, back up ~daily. caffeinate: idle sleep drops SSH and the upload.
      ProgramArguments = [
        "${pkgs.writeShellScript "borgmatic-daily" ''
          stamp="$HOME/Library/Logs/borgmatic/last-success"
          [ -n "$(/usr/bin/find "$stamp" -mmin -1200 2>/dev/null)" ] && exit 0
          /usr/bin/caffeinate -i ${lib.getExe config.programs.borgmatic.package} --stats && /usr/bin/touch "$stamp"
        ''}"
      ];
      ProcessType = "Background";
      RunAtLoad = true;
      StartInterval = 3600;
      StandardOutPath = "${config.home.homeDirectory}/Library/Logs/borgmatic/launchd-stdout.log";
      StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/borgmatic/launchd-stderr.log";
    };
  };
}
