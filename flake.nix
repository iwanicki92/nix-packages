{
  description = "Nix packages for projects and forks of iwanicki92";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      git-hooks,
    }:
    let
      inherit (nixpkgs) lib;

      systems = [ "x86_64-linux" ];
      forAllSystems = f: lib.genAttrs systems (system: f system nixpkgs.legacyPackages.${system});

      # Every pkgs/<name>/package.nix becomes the package <name>.
      packagesWith =
        callPackage:
        lib.packagesFromDirectoryRecursive {
          inherit callPackage;
          directory = ./pkgs;
        };
    in
    {
      packages = forAllSystems (_: pkgs: packagesWith pkgs.callPackage);

      overlays.default = final: _prev: packagesWith final.callPackage;

      checks = forAllSystems (
        system: pkgs: {
          pre-commit = git-hooks.lib.${system}.run {
            src = ./.;
            hooks = import ./hooks.nix { inherit lib pkgs; };
          };
        }
      );

      devShells = forAllSystems (
        system: pkgs:
        let
          inherit (self.checks.${system}) pre-commit;

          # A shell with a package's build inputs, for building its source
          # tree by hand. ccacheStdenv sends every compile through ccache,
          # which reads the user's own ccache configuration.
          buildShell =
            pkg:
            (pkgs.mkShell.override { stdenv = pkgs.ccacheStdenv; }) {
              name = pkg.pname;
              inputsFrom = [ pkg ];
              packages = [ pkgs.ccache ];
            };
        in
        lib.mapAttrs (_: buildShell) self.packages.${system}
        // {
          # Entering the shell installs the git hook. Nix names the shell
          # nix-packages-env, which a bash-prompt-prefix of (nix:$name)
          # would show, so the hook sets name back.
          default = pkgs.mkShell {
            name = "nix-packages";
            packages = pre-commit.enabledPackages;
            shellHook = pre-commit.shellHook + ''
              name=nix-packages
            '';
          };
        }
      );

      formatter = forAllSystems (_: pkgs: pkgs.nixfmt);
    };
}
