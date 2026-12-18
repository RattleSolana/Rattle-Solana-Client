#!/usr/bin/env bash
# Builds rattlesol with Rattle, skipping proofs (no Bazel needed for this step).
# Needs a bootstrapped compiler at refs/rattle/rattle/build/rattle, on x86-64 Linux.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
RATTLE_DIR="${RATTLE_DIR:-$ROOT/refs/rattle/rattle}"
LIBS=(core os access heap global alloc std)
cd "$RATTLE_DIR"
bazel build --output_groups=code $(printf '//library/%s ' "${LIBS[@]}")
mkdir -p "$ROOT/build"
build/rattle build --unproved --crate-name rattlesol --output "$ROOT/build/rattlesol" \
    --library-crates "$(IFS=,; echo "${LIBS[*]}")" \
    $(for c in "${LIBS[@]}"; do echo "$c=bazel-bin/library/$c/$c.rti"; done) \
    lib="$ROOT/lib/Lib.rt,core,std" \
    rattlesol="$ROOT/client/Main.rt,core,std,lib"
echo "built $ROOT/build/rattlesol"
