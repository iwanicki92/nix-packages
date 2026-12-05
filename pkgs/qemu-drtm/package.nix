# QEMU from the DRTM fork, which emulates the AMD and Intel dynamic launch.
# nixpkgs' QEMU with the fork as its source, the x86_64 target only, and
# libgcrypt for the RSA that the PSP DRTM service needs.
{
  lib,
  qemu,
  fetchFromGitHub,
  fetchFromGitLab,
  libgcrypt,
}:

let
  # A new fork release changes the tag and the hash together.
  tag = "drtm-11.1.50-2";
  hash = "sha256-J7Q54oNJNrQQFS3sDjvf70sFkF7sbl+IFLemt7/k4LM=";

  # QEMU's release tarball holds these meson subprojects, but a git tag does
  # not, and meson cannot download them in the sandbox. The revisions come
  # from the tag's subprojects/*.wrap files.
  subprojects = {
    keycodemapdb = {
      rev = "f5772a62ec52591ff6870b7e8ef32482371f22c6";
      hash = "sha256-GbZ5mrUYLXMi0IX4IZzles0Oyc095ij2xAsiLNJwfKQ=";
    };
    berkeley-softfloat-3 = {
      rev = "b64af41c3276f97f0e181920400ee056b9c88037";
      hash = "sha256-Yflpx+mjU8mD5biClNpdmon24EHg4aWBZszbOur5VEA=";
    };
    berkeley-testfloat-3 = {
      rev = "e7af9751d9f9fd3b47911f51a5cfd08af256a9ab";
      hash = "sha256-inQAeYlmuiRtZm37xK9ypBltCJ+ycyvIeIYZK8a+RYU=";
    };
  };

  fetchSubproject =
    name:
    { rev, hash }:
    fetchFromGitLab {
      owner = "qemu-project";
      repo = name;
      inherit rev hash;
    };

  # Already part of the fork's tree.
  droppedPatches = [ "fix-tls-tests-without-tasn1.patch" ];
in
(qemu.override {
  hostCpuTargets = [ "x86_64-softmmu" ];
}).overrideAttrs
  (prev: {
    pname = "qemu-drtm";
    version = lib.removePrefix "drtm-" tag;

    src = fetchFromGitHub {
      owner = "iwanicki92";
      repo = "qemu";
      inherit tag hash;
    };

    patches = builtins.filter (
      patch: !(builtins.elem (baseNameOf (toString patch)) droppedPatches)
    ) prev.patches;

    # The wrap files' patch_directory is applied by hand, because meson uses
    # a subproject directory that already exists as it is.
    postPatch =
      prev.postPatch
      + lib.concatStrings (
        lib.mapAttrsToList (name: sub: ''
          cp -r ${fetchSubproject name sub} subprojects/${name}
          chmod -R u+w subprojects/${name}
          if [ -d subprojects/packagefiles/${name} ]; then
            cp -r subprojects/packagefiles/${name}/. subprojects/${name}/
          fi
        '') subprojects
      );

    buildInputs = prev.buildInputs ++ [ libgcrypt ];

    # Without libgcrypt or nettle, QEMU's crypto layer has no RSA. Set
    # explicitly, so configure fails instead of building without it.
    configureFlags = prev.configureFlags ++ [ "--enable-gcrypt" ];

    # nixpkgs' script looks for upstream QEMU releases.
    passthru = removeAttrs prev.passthru [ "updateScript" ];

    meta = prev.meta // {
      description = "QEMU with emulated AMD and Intel DRTM (dynamic launch)";
      homepage = "https://github.com/iwanicki92/qemu/tree/drtm-txt";
      changelog = "https://github.com/iwanicki92/qemu/releases/tag/${tag}";
      mainProgram = "qemu-system-x86_64";
      maintainers = [ ];
      platforms = lib.platforms.linux;
    };
  })
