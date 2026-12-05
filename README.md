# nix-packages

A loose collection of Nix packages, mostly for projects I work on and my
forks of them. Each package builds from a pinned release of its project, so
anyone with Nix gets the same build.

## Packages

- `qemu-drtm`: QEMU from my [fork][qemu-fork] (branch `drtm-txt`), which
    emulates the AMD and Intel dynamic launch (DRTM). It builds only
    `qemu-system-x86_64`, with a GTK and an SDL display. Projects such as
    drtm-tests and drtm can use it to boot a DRTM launch without the
    hardware.

[qemu-fork]: https://github.com/iwanicki92/qemu

## Requirements

The repo is a Nix flake, so Nix with flakes enabled is the only tool it
needs. Where flakes are not enabled yet, add this line to `nix.conf`:

```text
experimental-features = nix-command flakes
```

The packages build for x86_64 Linux only.

## Building a package

To build a package from a checkout, run this in the repo root:

```sh
nix build .#qemu-drtm
```

The result is linked as `./result`, with the programs in `./result/bin`. To
build or run it without a checkout:

```sh
nix build github:iwanicki92/nix-packages#qemu-drtm
nix run github:iwanicki92/nix-packages#qemu-drtm -- --version
```

## Building from a checkout

Every package has a dev shell of the same name, with the package's build
dependencies and a compiler that goes through [ccache][ccache]. For
QEMU, run this in an empty build directory:

```sh
nix develop github:iwanicki92/nix-packages#qemu-drtm
/path/to/qemu/configure --target-list=x86_64-softmmu --enable-tpm --enable-gcrypt
ninja qemu-system-x86_64
```

[ccache]: https://ccache.dev

## Using the overlay

The flake also has an overlay, which adds every package of this repo to
another nixpkgs. In the `flake.nix` of another project, it looks like this:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nix-packages = {
      url = "github:iwanicki92/nix-packages";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, nix-packages, ... }:
    let
      pkgs = import nixpkgs {
        system = "x86_64-linux";
        overlays = [ nix-packages.overlays.default ];
      };
    in
    {
      devShells.x86_64-linux.default = pkgs.mkShell {
        packages = [ pkgs.qemu-drtm ];
      };
    };
}
```

A package built through the overlay uses that project's nixpkgs, so it may
differ from the one this repo builds. Use
`nix-packages.packages.x86_64-linux.qemu-drtm` instead to get exactly this
repo's build.

## Adding a package

Each package is a directory `pkgs/<name>/` with a `package.nix`, which the
flake finds by itself and exposes as `<name>`. The file is an ordinary
nixpkgs package function, called with `callPackage`.

## Hooks

The checks that run on `git commit` are declared in `hooks.nix` with
[git-hooks.nix][git-hooks]. They are the basic file checks, `codespell`,
`markdownlint-cli2`, and the Nix linters `nixfmt`, `statix` and `deadnix`.
Every tool comes from Nix, so nothing else has to be installed.

To install the git hook, enter the dev shell once in a new checkout:

```sh
nix develop
```

The shell also writes `.pre-commit-config.yaml`, which is generated and not
tracked. To run every check on the whole tree, as CI would:

```sh
nix flake check
```

To format the Nix files, run `nix fmt`.

[git-hooks]: https://github.com/cachix/git-hooks.nix
