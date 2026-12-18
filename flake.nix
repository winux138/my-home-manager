{
  description = "My home manager config";

  nixConfig = {
    extra-substituters = [ "https://hyprland.cachix.org" ];
    extra-trusted-public-keys = [
      "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
    ];
  };

  inputs = {
    nixpkgs.url = "nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "nixpkgs/nixos-unstable";

    hyprland.url = "github:hyprwm/Hyprland/5a78b5e927345860a27e2893bf894f97ee620c48";
    hyprland-plugins = {
      url = "github:hyprwm/hyprland-plugins/428bfcd1c9ee34965400bb359349f518140c9920";
      inputs.hyprland.follows = "hyprland";
    };
    monique = {
      url = "git+https://github.com/ToRvaLDz/monique?rev=d656eea5cbd4d79577442c818f66fce8876714c7";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nvf = {
      url = "github:NotAShelf/nvf";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    firefox-addons = {
      url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixgl = {
      url = "github:nix-community/nixGL";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-unstable,
      home-manager,
      nvf,
      firefox-addons,
      nixgl,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
      unstable = import nixpkgs-unstable { inherit system; };

      piPackage =
        if nixpkgs.lib.versionAtLeast unstable.pi-coding-agent.version "1.6.0" then
          unstable.pi-coding-agent
        else
          unstable.pi-coding-agent.overrideAttrs (
            finalAttrs: _: {
              version = "1.6.0";
              src = unstable.fetchFromGitHub {
                owner = "earendil-works";
                repo = "pi";
                tag = "v${finalAttrs.version}";
                hash = "sha256-UVQnOMYikjxi7JREcxPZh/Uamy0l4rBvhawHR/MZZgo=";
              };
              npmDeps = unstable.fetchNpmDeps {
                inherit (finalAttrs) src;
                hash = "sha256-V7fRy44X50tqfFewWQ/k5UjvUt+AoMOZkTw/v0bib6o=";
              };
              modelData = unstable.fetchurl {
                url = "https://registry.npmjs.org/@earendil-works/pi-ai/-/pi-ai-${finalAttrs.version}.tgz";
                hash = "sha256-1oMS7FdLyVnLf+4m2k9IdtBnrtm7vnbodjWeYNIpR0c=";
              };
            }
          );
      # An unrelated file manager is also named rodeo. Prefer only the Herdr client.
      rodeo =
        if builtins.elem (unstable.rodeo.meta.homepage or null) [
          "https://github.com/lukeed/rodeo"
          "https://rodeo.lukeed.com"
        ] then
          unstable.rodeo
        else
          unstable.callPackage ./rodeo.nix { };
      ona = pkgs.callPackage ./ona.nix { };
      onaNew = pkgs.writeShellApplication {
        name = "ona-new";
        runtimeInputs = [
          ona
          unstable.herdr-core
          pkgs.jq
          pkgs.coreutils
          pkgs.gnutar
        ];
        runtimeEnv.ONA_HOME_MANAGER_FLAKE = "${self.outPath}";
        # Keep the private project URL and provisioning logic out of this flake.
        text = ''
          export PATH="$PATH:${pkgs.openssh}/bin"
          exec ${pkgs.bash}/bin/bash "$HOME/Work/ona/scripts/ona-new" "$@"
        '';
      };

      # Standalone neovim, reusing the exact settings from neovim.nix.
      neovim =
        (nvf.lib.neovimConfiguration {
          inherit pkgs;
          modules = [ { config.vim = (import ./neovim.nix { inherit pkgs; }).programs.nvf.settings.vim; } ];
        }).neovim;

      officeHome = home-manager.lib.homeManagerConfiguration {
        extraSpecialArgs = { inherit inputs home-manager unstable nixgl piPackage onaNew; };
        inherit pkgs;
        modules = [
          inputs.nvf.homeManagerModules.default
          { home.packages = [ ona onaNew unstable.herdr-core rodeo ]; }
          ./home-office.nix
        ];
      };
      hyprlandTest = officeHome.config.my.hyprlandTest;
    in
    {
      # Binaries exposed by this flake. Run any of them with:
      #   nix run github:<owner>/<repo>#<name>
      # Add more by dropping another entry in packages/apps below.
      packages.${system} = {
        inherit ona rodeo;
        neovim = neovim;
        # For hosts without ubuntu-office Home Manager: `nix profile install .#pi`.
        # ubuntu-office already installs this same package.
        pi = piPackage;
        # Home Manager from this flake's locked input. Hosts without it installed can
        # `nix run .#home-manager -- switch --flake .#<config>`; resolving
        # `home-manager/release-26.05` instead goes through api.github.com, which
        # rate-limits anonymous requests from shared-egress containers.
        home-manager = home-manager.packages.${system}.home-manager;
      };

      apps.${system} = {
        neovim = {
          type = "app";
          program = "${neovim}/bin/nvim";
        };
        pi = {
          type = "app";
          program = nixpkgs.lib.getExe piPackage;
        };
      };

      devShells.${system}.hyprland-test = pkgs.mkShellNoCC {
        packages = [
          hyprlandTest.blueLight
          hyprlandTest.gatherWindows
          hyprlandTest.hyprlandWrapped
          hyprlandTest.outputId
          hyprlandTest.syncOutputs
          hyprlandTest.xwaylandLauncher
          pkgs.foot
          pkgs.grim
          pkgs.jq
          pkgs.python3
          pkgs.socat
          pkgs.wev
          pkgs.wlrctl
          pkgs.wtype
          pkgs.xmessage
        ];
        env = {
          INNER_HYPRLAND_CONFIG = hyprlandTest.innerConfig;
          OUTER_HYPRLAND_CONFIG = hyprlandTest.outerConfig;
        };
      };

      homeConfigurations = {
        ubuntu-home = home-manager.lib.homeManagerConfiguration {
          extraSpecialArgs = { inherit inputs unstable; };
          inherit pkgs;
          modules = [
            inputs.nvf.homeManagerModules.default
            ./home.nix
          ];
        };
        ubuntu-office = officeHome;
        # Scratch Ona VM account. Keep Ona's Bash setup and default shell.
        ona-scratch = home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          extraSpecialArgs = { inherit piPackage; };
          modules = [
            ./cli-common.nix
            ./fish.nix
            ./pi.nix
            {
              targets.genericLinux.enable = true;
              programs.helix = {
                enable = true;
                defaultEditor = true;
              };
              home = {
                packages = with pkgs; [
                  delta
                  git-lfs
                  lazygit
                  neovim # Configured package defined above, not pkgs.neovim.
                  pandoc
                  plantuml
                ];
                username = "vscode";
                homeDirectory = "/home/vscode";
                stateVersion = "26.05";
              };
            }
          ];
        };
        # Headless container / devcontainer: terminal tooling only, runs as root.
        ona = home-manager.lib.homeManagerConfiguration {
          extraSpecialArgs = { inherit inputs unstable piPackage; };
          inherit pkgs;
          modules = [
            inputs.nvf.homeManagerModules.default
            ./home-container.nix
          ];
        };
      };
    };
}
