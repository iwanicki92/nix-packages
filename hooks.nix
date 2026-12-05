# The hooks that run on 'git commit' and in 'nix flake check'.
{ lib, pkgs }:

{
  check-added-large-files.enable = true;
  check-merge-conflicts.enable = true;
  check-symlinks.enable = true;
  check-yaml.enable = true;
  check-toml.enable = true;
  detect-private-keys.enable = true;
  end-of-file-fixer.enable = true;
  trim-trailing-whitespace.enable = true;
  mixed-line-endings.enable = true;

  # git-hooks.nix has no ready-made hook for these two.
  codespell = {
    enable = true;
    name = "codespell";
    package = pkgs.codespell;
    entry = lib.getExe pkgs.codespell;
    types = [ "text" ];
  };
  markdownlint-cli2 = {
    enable = true;
    name = "markdownlint-cli2";
    package = pkgs.markdownlint-cli2;
    entry = lib.getExe pkgs.markdownlint-cli2;
    types = [ "markdown" ];
  };

  nixfmt.enable = true;
  statix.enable = true;
  deadnix.enable = true;
}
