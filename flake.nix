{
  description = "dotfiles";

  inputs = {
    # The only place the release is pinned: bump all three branches together.
    # bootstrap.sh runs darwin-rebuild/home-manager from these locked inputs.
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.11";
    nix-darwin.url = "github:nix-darwin/nix-darwin/nix-darwin-26.11";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager/release-26.11";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    nix-homebrew.url = "github:zhaofengli/nix-homebrew";
  };

  outputs = inputs@{ self, nix-darwin, nix-homebrew, home-manager, nixpkgs }:
    let
      # DOTFILES_USER from the gitignored .env, exported by bootstrap.sh and
      # rebuild.sh with --impure (AGENTS.md). The fallback is only for pure
      # evaluation, and no real user, so a forgotten --impure is loud.
      envUser = builtins.getEnv "DOTFILES_USER";
      user = if envUser != "" then envUser else "dotfiles-user-not-set";
      # rebuild.sh and bootstrap.sh read this back, so a rename is only here
      hostLabel = "mac";
      # Every target is built once per setup profile and BLOCKCHAIN_DEV value,
      # told apart by the output name's suffix. usePersonalSetup adds personal
      # apps and full TeX Live. The machine's choice is in the gitignored .env,
      # which setup-env.sh turns into the suffix (README.md, "Setup profile").
      profiles = [
        { suffix = ""; usePersonalSetup = true; }
        { suffix = "-basic"; usePersonalSetup = false; }
      ];
      setups = builtins.concatMap (p: [
        (p // { blockchainDev = false; })
        (p // { suffix = "${p.suffix}-blockchain"; blockchainDev = true; })
      ]) profiles;
      # Ubuntu 22.04 has no nix-darwin equivalent, so its path is standalone
      # home-manager (below) instead of a darwinConfigurations-style system
      # config: no root, no sudo, no Homebrew.
      linuxSystems = [ "x86_64-linux" "aarch64-linux" ];

      mkDarwin = { usePersonalSetup, blockchainDev, ... }: nix-darwin.lib.darwinSystem {
        specialArgs = { inherit user usePersonalSetup blockchainDev; };
        modules = [
          ./configuration.nix
          nix-homebrew.darwinModules.nix-homebrew
          home-manager.darwinModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.backupFileExtension = "before-home-manager";
            home-manager.extraSpecialArgs = { inherit user usePersonalSetup blockchainDev; };
            home-manager.users.${user} = import ./home.nix;
          }
        ];
      };

      mkHome = system: { usePersonalSetup, blockchainDev, ... }: home-manager.lib.homeManagerConfiguration {
        pkgs = import nixpkgs { inherit system; config.allowUnfree = true; };
        extraSpecialArgs = { inherit user usePersonalSetup blockchainDev; };
        modules = [ ./home.nix ];
      };
    in
    {
      # "mac", "mac-basic", "mac-blockchain", "mac-basic-blockchain".
      darwinConfigurations = builtins.listToAttrs (map (setup: {
        name = "${hostLabel}${setup.suffix}";
        value = mkDarwin setup;
      }) setups);

      # bootstrap.sh/rebuild.sh select "${user}@$(uname -m)-linux" on Ubuntu,
      # plus the same suffixes .env selects.
      homeConfigurations = builtins.listToAttrs (builtins.concatLists (map (system:
        map (setup: {
          name = "${user}@${system}${setup.suffix}";
          value = mkHome system setup;
        }) setups) linuxSystems));

      # Read by the LifeOS page via lifeos/tools.json; see lifeos/tools.nix.
      lifeosTools = import ./lifeos/tools.nix { inherit (nixpkgs) lib; };
    };
}
