{
  description = "bun plus the unpatched upstream bun runtime, for portable `bun build --compile` output";

  # Pin to the same nixpkgs revision as the Flox catalog bun, so the compiler
  # and the embedded runtime are always the exact same bun release.
  inputs.nixpkgs.url = "github:flox/nixpkgs/f13cc2263db2091fb4650f8029eb334455cbde33";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
      forAll = f: nixpkgs.lib.genAttrs systems (s: f nixpkgs.legacyPackages.${s});
    in {
      packages = forAll (pkgs: {
        default = pkgs.runCommand "bun-portable-${pkgs.bun.version}" {
          nativeBuildInputs = [ pkgs.unzip ];
          # Don't let stdenv's fixup touch the runtime: it must keep the
          # standard /lib64 (or /lib) dynamic loader and no RPATH.
          dontPatchELF = true;
          dontStrip = true;
          dontFixup = true;
        } ''
          mkdir -p $out/bin $out/libexec/bun-portable
          # The Nix-patched bun, for running bun on this machine.
          ln -s ${pkgs.bun}/bin/bun $out/bin/bun
          ln -s ${pkgs.bun}/bin/bunx $out/bin/bunx
          # The untouched upstream release binary that nixpkgs builds bun from.
          # It is only ever read as data by --compile-executable-path.
          # (Linux only: on macOS nixpkgs doesn't rewrite bun's loader, so
          # there is nothing to fix.)
          ${pkgs.lib.optionalString pkgs.stdenv.isLinux ''
            unzip -j ${pkgs.bun.src} '*/bun' -d $out/libexec/bun-portable
            chmod 0555 $out/libexec/bun-portable/bun
          ''}
        '';
      });
    };
}
