#!/usr/bin/env bash
# Clones Rattle into refs/ and prints how to build its compiler.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p refs
[ -d refs/rattle ] || git clone --depth 1 https://github.com/anthropics/rattle.git refs/rattle
echo "Next: build Rattle (x86-64 Linux, 32 GiB, 4-6 hours). See docs/BUILDING.md:"
echo "  cd refs/rattle/rattle && (cd ../antt && rustup target add x86_64-unknown-linux-musl) && ./bootstrap.sh"
