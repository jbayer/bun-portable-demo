# bun, plus the unpatched upstream bun runtime for portable
# `bun build --compile` output (via --compile-executable-path).
{ lib, stdenvNoCC, unzip, bun }:

stdenvNoCC.mkDerivation {
  pname = "bun-portable";
  inherit (bun) version;
  dontUnpack = true;
  nativeBuildInputs = [ unzip ];
  # Keep stdenv's fixup away from the runtime: it must keep the
  # standard /lib64 (or /lib) loader and no RPATH.
  dontPatchELF = true;
  dontStrip = true;
  dontFixup = true;

  installPhase = ''
    mkdir -p $out/bin $out/libexec/bun-portable
    # The Nix-patched bun, for running bun on this machine.
    ln -s ${bun}/bin/bun $out/bin/bun
    ln -s ${bun}/bin/bunx $out/bin/bunx
    # The untouched upstream release binary nixpkgs builds bun from.
    # bun only reads it as data, via --compile-executable-path.
    # (Linux only: nixpkgs doesn't rewrite bun's loader on macOS.)
    ${lib.optionalString stdenvNoCC.isLinux ''
      unzip -j ${bun.src} '*/bun' -d $out/libexec/bun-portable
      chmod 0555 $out/libexec/bun-portable/bun
    ''}
  '';

  passthru = { inherit bun; };
  meta = {
    description = "bun plus the unpatched upstream runtime for portable --compile output";
    platforms = [ "x86_64-linux" "aarch64-linux" ];
  };
}
