# Verification

What Rattle proves about this client, what it doesn't, and what it trusts.

## What is proved

**Nothing yet.** Until the client is built with the Rattle compiler (stage M1 in [ROADMAP.md](ROADMAP.md)), its modules are only tested with stock Rust.

After M1, `bazel build //client:rattlesol` succeeds only if every compiled module is proved **memory safe**: no out-of-bounds access, no use after free, no undefined behavior. In Rattle's Rust dialect an overflow, a division by zero or a bad index aborts the process instead. Rattle's verified backends then prove that the x86-64 executable keeps the meaning of the compiled program.

## What is not proved

- **Functional correctness.** Memory safety doesn't say that SHA-256 computes SHA-256, or that a block is checked correctly. That needs contracts, which come module by module (see "After that" in the roadmap). Until then, known-answer tests stand in for them.
- **That the node doesn't abort or hang.** The dialect aborts on overflow and bad indices, and nothing proves it terminates.
- **Modules that aren't compiled.** A module that `lib/Lib.rt`, `lib/Crypto.rt` or `lib/Solana.rt` doesn't list isn't compiled, so nothing is claimed about it.
- **Unproved builds.** `scripts/build-unproved.sh` and `scripts/rust-check.sh` prove nothing.

## What is trusted

- **Rattle's front end.** The step from source to MIR, Rattle's intermediate language, is trusted, and so is the Rust dialect's desugaring.
- **Rattle's model of the machine.** Proofs end at a formal model of x86-64 and Linux, whose match with the real ones is tested, not proved. It assumes the processor and kernel have no bugs and that nothing else writes to the process's memory.
- **AnTT, its proof checker, and the `rattle` executable,** which links AnTT and musl and isn't itself verified.
- **Rattle is a research preview** and not security audited. See its [threat model](https://github.com/anthropics/rattle/blob/main/rattle/docs/THREAT_MODEL.md).

## Evidence from mainnet

Stages M2 to M5 each end with a run on mainnet. Their records go in `docs/runs/`: logs, the hashes reached, and a script that checks them, so anyone can check a claim without running a node.
