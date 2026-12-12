#!/usr/bin/env bash
# Compile src/index.ts into one self-contained executable.
# Inside the Flox environment on Linux, embed the unpatched upstream bun
# runtime so the output uses the standard /lib64 loader instead of /nix/store.
set -euo pipefail
args=(build --compile src/index.ts --outfile dist/event-loop-monitor)
if [ -n "${BUN_PORTABLE_RUNTIME:-}" ]; then
  args+=("--compile-executable-path=$BUN_PORTABLE_RUNTIME")
fi
exec bun "${args[@]}" "$@"
