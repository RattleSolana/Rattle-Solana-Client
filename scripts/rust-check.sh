#!/usr/bin/env bash
# Until a Rattle compiler is at hand: compiles the modules written in Rattle with stock
# Rust and runs their tests. The Rust dialect is close to Rust, so this checks
# their logic. It is NOT a Rattle build: nothing is proved, and Rattle may
# still reject code that rustc accepts.
#
# It copies lib/ and client/ into build/rustcheck as .rs files and drops the two
# Rattle-only attributes. Only modules that Lib.rt lists are compiled, so the
# reference files that aren't written in Rattle yet are ignored.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
W="$ROOT/build/rustcheck"
rm -rf "$W/src"
for dir in lib client; do
    (cd "$ROOT" && find "$dir" -name '*.rt') | while read -r f; do
        mkdir -p "$W/src/$(dirname "$f")"
        grep -v -e '^#!\[dialect(' -e '^#!\[targets(' "$ROOT/$f" > "$W/src/${f%.rt}.rs"
    done
done
mkdir -p "$W/lib" "$W/client"
printf '[workspace]\nmembers = ["lib", "client"]\nresolver = "2"\n\n[workspace.lints.rust]\nnon_snake_case = "allow"\n' > "$W/Cargo.toml"
printf '[package]\nname = "lib"\nversion = "0.0.0"\nedition = "2024"\n\n[lib]\npath = "../src/lib/Lib.rs"\n\n[lints]\nworkspace = true\n' > "$W/lib/Cargo.toml"
printf '[package]\nname = "client"\nversion = "0.0.0"\nedition = "2024"\n\n[[bin]]\nname = "rattlesol"\npath = "../src/client/Main.rs"\n\n[dependencies]\nlib = { path = "../lib" }\n\n[lints]\nworkspace = true\n' > "$W/client/Cargo.toml"
cd "$W"
cargo test
cargo build
echo "run: $W/target/debug/rattlesol"
