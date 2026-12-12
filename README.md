# bun-portable

Build single-file bun executables in a Flox environment that run on ordinary
Linux machines without Nix, such as Rocky Linux or Debian. No patchelf needed.

For a step-by-step walkthrough with diagrams and test results, see
[Portable bun executables from Flox](https://jbayer.github.io/bun-portable-demo/Portable-bun-executables-from-Flox.html)
(source: [docs/Portable-bun-executables-from-Flox.html](docs/Portable-bun-executables-from-Flox.html)).

## The problem

`bun build --compile` copies the running `bun` executable and appends your
bundle to it. The nixpkgs `bun` (the one Flox installs) is the upstream release
binary with its ELF loader (`PT_INTERP`) rewritten to a glibc in `/nix/store`.
The compiled app inherits that loader path, so it only starts where that exact
store path exists. Anywhere else the kernel stops it:

```
$ readelf -l dist/naive | grep interpreter
[Requesting program interpreter: /nix/store/754mnx…-glibc-2.44-57/lib/ld-linux-x86-64.so.2]
$ ./naive            # on Rocky 9
cannot execute: required file not found
```

## The fix

nixpkgs builds `bun` from the official release zip (`bun.src`), so the
unpatched binary is already available. On x86_64 it's the baseline build,
which doesn't require AVX2.

`.flox/pkgs/bun-portable.nix` is a [Flox Nix expression build][expr] that
packages both:

- `bin/bun` is the normal Nix bun, for running bun on the build machine.
- `libexec/bun-portable/bun` is the untouched upstream binary, used as the
  runtime via `bun build --compile --compile-executable-path=…`.

Both come from the same `bun` derivation, so the compiler and the embedded
runtime are always the same release.

[expr]: https://flox.dev/docs/concepts/nix-expression-builds

## Files

| File | Purpose |
| --- | --- |
| `.flox/pkgs/bun-portable.nix` | The package: bun plus the unpatched upstream runtime |
| `.flox/env/manifest.toml` | Installs the published package and exports `BUN_PORTABLE_RUNTIME` on activation |
| `scripts/build.sh` | Runs `bun build --compile`, adding `--compile-executable-path` when `BUN_PORTABLE_RUNTIME` is set |
| `src/index.ts` | Sample app: prints bun's version, platform and worst event-loop lag, then exits |

## Publish the package

Files in `.flox/pkgs` must be tracked by git. `flox publish` needs a clean
tree on a branch that tracks a remote. Run it once on each Linux architecture:

```sh
flox build bun-portable                 # optional local check: ./result-bun-portable
flox publish -o <org> bun-portable      # on x86_64-linux, then on aarch64-linux
```

## Use it in a project

```sh
flox install <org>/bun-portable
```

Add the hook to `.flox/env/manifest.toml`:

```toml
[hook]
on-activate = '''
  if [ -x "$FLOX_ENV/libexec/bun-portable/bun" ]; then
    export BUN_PORTABLE_RUNTIME="$FLOX_ENV/libexec/bun-portable/bun"
  fi
'''
```

Then build:

```sh
flox activate -- bun run build
```

On a machine where bun came from the curl installer, `bun run build` works the
same without Flox, because the runtime variable is simply unset.

## Verify

```sh
readelf -l dist/event-loop-monitor | grep interpreter   # /lib64/ld-linux-x86-64.so.2
grep -c /nix/store dist/event-loop-monitor               # 0
docker run --rm -v "$PWD/dist":/dist rockylinux:9-minimal /dist/event-loop-monitor
```

Tested with Flox 1.21 and bun 1.4.4. On x86_64 and aarch64, the binaries ran
on Rocky Linux 9 (glibc 2.34) and Debian 12 (glibc 2.36), with no network.

## Caveats

- **Upgrading bun.** An expression build uses the nixpkgs revision the Flox
  catalog supplies at build time, not your environment's lock. To move to a
  new bun, run `flox publish` again on each architecture.
- **Linux only.** The package is published for `x86_64-linux` and
  `aarch64-linux`. On macOS, nixpkgs doesn't rewrite bun's loader, so use
  catalog `bun` there. That setup hasn't been tested.
- **Cross targets.** `--target` for a different OS or architecture makes bun
  download that runtime from upstream, as usual. Those runtimes are already
  portable.
- **Visibility.** A package in a personal catalog can only be installed by its
  owner. Publish to an organization catalog to share it.

## Developing in containers on Apple Silicon

- Under Rosetta (`--platform linux/amd64`), Nix needs `filter-syscalls = false`
  in `/etc/nix/nix.conf`.
- `flox publish` must reach the git remote. Forward the SSH agent with
  `-v /run/host-services/ssh-auth.sock:/run/host-services/ssh-auth.sock -e SSH_AUTH_SOCK=/run/host-services/ssh-auth.sock`.

## License

MIT. See [LICENSE](LICENSE).
