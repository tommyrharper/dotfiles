# ./tools.nix into package lists for one platform, shared by configuration.nix
# and home.nix. Reference: README.md ("Package metadata").
{ lib, usePersonalSetup, blockchainDev, currentPlatform }:

let
  tools = import ./tools.nix;

  # Decision 1: is the tool wanted on this machine's setup at all?
  isEnabled = t:
    t.scope == "basic"
    || (t.scope == "personal" && usePersonalSetup)
    || (t.scope == "blockchain" && blockchainDev);

  # Decision 2: does the tool apply to the OS we're installing onto?
  isForCurrentPlatform = t:
    t.platform == "all" || t.platform == currentPlatform;

  # Decision 3a: on any OS, a stable "all" package is Nix-managed - it is
  # never macOS/Ubuntu-specific, so nix.enable=false aside, Nix owns it.
  useNix = t:
    isForCurrentPlatform t
    && t.updatePolicy == "stable"
    && t.platform != "macos";

  hasHomebrew = t: t.hasHomebrew or true;

  # Decision 3b: on macOS, fast-moving or macOS-only tools use Homebrew,
  # if they have a formula.
  useHomebrew = t:
    currentPlatform == "macos"
    && isForCurrentPlatform t
    && (t.platform == "macos" || t.updatePolicy == "fast")
    && hasHomebrew t;

  # Decision 3c: fast-moving tools use a native installer wherever Homebrew
  # doesn't own them: always on Ubuntu, and on macOS for a tool with no formula
  # (hasHomebrew = false), which useHomebrew above excludes.
  useNative = t:
    isForCurrentPlatform t
    && t.updatePolicy == "fast"
    && (currentPlatform == "ubuntu"
        || (currentPlatform == "macos" && !hasHomebrew t));

  isCaskTool = t: t.isCask or false;
  brewName = t: t.brewName or t.name;
  nixName = t: t.nixName or t.name;
  nativeInstallUrl = t: t.nativeInstallUrl or null;
  nativeInstallNpmPackage = t: t.nativeInstallNpmPackage or null;
  nativeInstallUvTool = t: t.nativeInstallUvTool or null;
  nativeInstallBinName = t: t.nativeInstallBinName or t.name;
  openAtLogin = t: t.openAtLogin or null;
  masId = t: t.masId or null;
  isMasTool = t: masId t != null;

  enabled = lib.filter isEnabled tools;
  nativeTools = lib.filter useNative enabled;
in
{
  inherit isEnabled isForCurrentPlatform useNix useHomebrew useNative hasHomebrew isCaskTool brewName nixName nativeInstallUrl nativeInstallNpmPackage nativeInstallUvTool nativeInstallBinName openAtLogin masId isMasTool;
  nixTools = lib.filter useNix enabled;
  brewTools = lib.filter (t: useHomebrew t && !isCaskTool t && !isMasTool t) enabled;
  caskTools = lib.filter (t: useHomebrew t && isCaskTool t) enabled;
  masTools = lib.filter (t: useHomebrew t && isMasTool t) enabled;
  inherit nativeTools;
  loginApps = map openAtLogin (lib.filter (t: useHomebrew t && openAtLogin t != null) enabled);
  # Of the useNative-selected tools, only the subset with a working,
  # unattended installer actually wired up - see tools.nix's nativeInstallUrl
  # comment for each tool's non-interactive install path and why it's safe
  # to run unattended from home.activation.
  nativeInstallTools = lib.filter (t: nativeInstallUrl t != null || nativeInstallNpmPackage t != null || nativeInstallUvTool t != null) nativeTools;
}
