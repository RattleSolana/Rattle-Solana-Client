# Writing a module

## Modules

`client/` and `lib/` hold one `.rt` file per module, each a Rattle module in the Rust dialect. A module is compiled once it is listed: `lib/Lib.rt` lists the top-level modules and folders, `lib/Crypto.rt` and `lib/Solana.rt` list the modules in theirs, and `client/Main.rt` is the node's root.

## Adding or changing a module

1. **Write it in Rattle's Rust dialect.** Byte arrays are `&[u8]` or `Vec<u8>`, offsets are `usize`, names are `snake_case`, and IO is ordinary functions that return values or `io::Result`. Use `wrapping_add` and the like where arithmetic is meant to wrap: in the dialect, an overflow aborts.
2. **List it**: add `pub mod Name;` to `lib/Lib.rt`, `lib/Crypto.rt` or `lib/Solana.rt`, or to a new `lib/Net.rt` or `lib/Encoding.rt`.
3. **Test it.** Add `#[test]` functions with known-answer vectors: RFC or FIPS vectors for cryptography, and real mainnet bytes for the protocol. Run `scripts/rust-check.sh`.
4. **Build it with Rattle**: `bazel build //client:rattlesol` (see [BUILDING.md](BUILDING.md)).

## Rules for the Rust dialect

- No `unsafe`, raw pointers or FFI: they need hand-written proofs, or leave the module unproved.
- Anything read from the network is untrusted. Read through `Solana/Wire`, which never indexes out of bounds, and compare lengths from the wire with the buffer before doing arithmetic with them.
- Prefer `for` loops, slices and indices to iterator chains and closures. They are easier to give contracts later.
- Rattle's [dialect README](https://github.com/anthropics/rattle/blob/main/rattle/tests/dialect/README.md) lists how it differs from Rust.

## Later: contracts

To prove more than memory safety, keep the file and take it out of the dialect with `#![dialect(Rattle)]` at its top. Then add `requires` and `ensures` clauses, write the specification in AnTT under `lib/specs/` and the proofs under `lib/proofs/`, and build until no goal is open. Rattle's [guide](https://github.com/anthropics/rattle/blob/main/rattle/docs/GUIDE.md) explains how.
