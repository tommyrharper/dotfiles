{ user, lib, pkgs, usePersonalSetup, blockchainDev, ... }:

let
  currentPlatform = "macos";
  sel = import ./tool-selection.nix { inherit lib usePersonalSetup blockchainDev currentPlatform; };
in
{
  # Determinate already manages the Nix daemon, so nix-darwin shouldn't.
  nix.enable = false;

  nixpkgs.config.allowUnfree = true;
  nixpkgs.hostPlatform = "aarch64-darwin"; # use x86_64-darwin for Intel CPU

  system.primaryUser = user;
  users.users.${user} = {
    home = "/Users/${user}";
  };
  system.stateVersion = 6;
  environment.systemPackages = map (t: pkgs.${sel.nixName t}) sel.nixTools;
  system.defaults = {
    NSGlobalDomain = {
      AppleInterfaceStyle = "Dark";
      # 1=15ms, 2=30ms
      KeyRepeat = 1;          # fast key repeat. lower is faster.
      # 10=150ms, 15=225ms
      InitialKeyRepeat = 10;  # short delay before repeat. lower is faster
      # _HIHideMenuBar = true;  # auto-hide the menu bar
      AppleShowAllExtensions = true;
    };
    dock.autohide = true;
    # finder.FXPreferredViewStyle = "Nlsv";  # list view by default
    # finder.CreateDesktop = false;          # clean desktop
    # trackpad.Clicking = true;              # tap to click
    CustomUserPreferences = {
      "com.apple.symbolichotkeys" = {
        AppleSymbolicHotKeys = {
          # Free up ctrl+space for wezterm's leader key (was "Select the
          # previous input source").
          "60" = { enabled = false; };
        };
      };
    };
  };
  # Per-domain DNS from the gitignored split-dns.private, read at activation
  # so the domains and IPs never enter the store or git. See README.md.
  system.activationScripts.postActivation.text = ''
    /bin/bash ${./split-dns.sh} /Users/${user}/.dotfiles/split-dns.private \
      || echo "WARNING: split-dns.sh failed, see above" >&2
    # Run as the user in their GUI session: System Events owns Login Items.
    loginApps=()
    for app in ${lib.escapeShellArgs (map (a: "/Applications/${a}.app") sel.loginApps)}; do
      if [ -d "$app" ]; then loginApps+=("$app")
      else echo "WARNING: $app is not installed, so not in Login Items" >&2; fi
    done
    if [ ''${#loginApps[@]} -gt 0 ]; then
      /bin/launchctl asuser "$(/usr/bin/id -u ${user})" /usr/bin/sudo -u ${user} \
        /usr/bin/osascript ${./login-items.applescript} "''${loginApps[@]}" \
        || echo "WARNING: adding Login Items failed, see above" >&2
    fi
    { /usr/bin/dscacheutil -flushcache && /usr/bin/killall -HUP mDNSResponder; } || true
  '';
  # After nix-homebrew's prefix setup (mkBefore), before `brew bundle`.
  system.activationScripts.homebrew.text = lib.mkOrder 600 ''
    /usr/bin/sudo --user=${user} --set-home /opt/homebrew/bin/brew update --quiet \
      || echo "WARNING: brew update failed, see above" >&2
  '';
  nix-homebrew = {
    enable = true;
    inherit user;
    autoMigrate = true;
  };
  homebrew = {
    enable = true;
    onActivation.cleanup = "zap";  # remove anything not listed here
    # Updated by the activation script above instead: auto-update re-execs brew with a filtered PATH, so
    # `brew bundle` stops finding `mas` and every masApps entry fails.
    onActivation.autoUpdate = false;
    onActivation.extraFlags = [ "--force" ];
    brews = map sel.brewName sel.brewTools;
    casks = map sel.brewName sel.caskTools;
    masApps = lib.listToAttrs (map (t: lib.nameValuePair t.name (sel.masId t)) sel.masTools);
  };
}
