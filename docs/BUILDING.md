# Building

## What you need

Rattle has no prebuilt releases. Its compiler is bootstrapped from source, on and for **x86-64 Linux**:

- 12 cores and 32 GiB of memory (more cores make it faster), and about 100 GB of disk if you run Rattle's own tests
- [rustup](https://rustup.rs), Bash 4.4 or later, GNU coreutils 8.31 or later, and network access
- [Bazel](https://bazel.build) 9.3.1 (the version is pinned in `.bazelversion`)

An arm64 Mac can't build it directly, and x86 emulation is too slow and too short of memory. A rented x86-64 Linux machine with 16 cores and 64 GB works well.

## 1. Build Rattle

```sh
scripts/setup.sh    # clones Rattle into refs/rattle
cd refs/rattle/rattle
(cd ../antt && rustup target add x86_64-unknown-linux-musl)
./bootstrap.sh      # 4-6 hours, and it can be silent for an hour
```

The compiler ends up in `refs/rattle/rattle/build/rattle`. `MODULE.bazel` expects Rattle in `refs/rattle/rattle`. To use another checkout, change its `local_path_override`.

## 2. Build the client

**Fast, without proofs.** Rattle makes no guarantees for this build.

```sh
scripts/build-unproved.sh
./build/rattlesol
```

**Full, with proofs.** Every compiled module is proved memory safe, or the build fails.

```sh
bazel build //client:rattlesol
```

The first build checks Rattle's own logic and standard library, which takes a few minutes on 12 cores. While editing, `bazel run //lib:lib.dev` rechecks only what changed.

## Without a Rattle toolchain

```sh
scripts/rust-check.sh
build/rustcheck/target/debug/rattlesol
```

This copies the compiled modules into `build/rustcheck` as `.rs` files, drops the two Rattle-only attributes, and builds and tests them with stock Rust. The Rust dialect is close enough to Rust that this checks their logic. It isn't a Rattle build: nothing is proved, and Rattle may still reject code that rustc accepts.
