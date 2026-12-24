# What the LifeOS page lists: each tool in ../tools.nix and which installer owns it per OS,
# decided by ../tool-selection.nix itself. Regenerate lifeos/tools.json with:
#   nix eval --json .#lifeosTools | jq . > lifeos/tools.json
{ lib }:

let
  installer = currentPlatform:
    let s = import ../tool-selection.nix { inherit lib currentPlatform; usePersonalSetup = true; blockchainDev = true; };
    in t:
      if s.useHomebrew t && s.isMasTool t then "Mac App Store, by hand"
      else if s.useHomebrew t then (if s.isCaskTool t then "Homebrew cask" else "Homebrew")
      else if s.useNix t then "Nix"
      else if s.useNative t then
        (if s.nativeInstallUrl t != null then "its own installer"
         else if s.nativeInstallNpmPackage t != null then "npm"
         else if s.nativeInstallUvTool t != null then "uv tool"
         else "no installer wired")
      else null;
  macos = installer "macos";
  ubuntu = installer "ubuntu";
in
map (t: {
  inherit (t) name scope updatePolicy;
  via = { macos = macos t; ubuntu = ubuntu t; };
}) (lib.sort (a: b: a.name < b.name) (import ../tools.nix))
