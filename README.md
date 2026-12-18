<h1 align="center">Rattle Client</h1>

<p align="center">
  <b>A Solana validator client written in <a href="https://github.com/anthropics/rattle">Rattle</a>, the language whose compiler proves its output down to the machine code.</b>
</p>

<p align="center">
  <a href="#what-it-does">What it does</a> ·
  <a href="#install">Install</a> ·
  <a href="#how-it-works">How it works</a> ·
  <a href="#rattle-amm">Rattle AMM</a> ·
  <a href="#repository-map">Repository map</a> ·
  <a href="#limits-and-roadmap">Roadmap</a> ·
  <a href="#license">License</a>
</p>

## The Rattle Client project

[Rattle](https://github.com/anthropics/rattle) is a Rust-like language with dependent types. Its compiler proves that every program it builds is memory safe, and its backends prove that the x86-64 executable they emit does what the program says. Solana validators run on x86-64 Linux, so a Solana client in Rattle can carry those guarantees all the way down to the bytes the machine runs.

| Part | What it is |
|---|---|
| **The client** (`rattlesol`) | A Solana node written in Rattle, in `client/` |
| **The library** | The protocol, cryptography and encodings it is built from, in `lib/` |
| **Rattle AMM** | A constant-product token exchange and launchpad program for Solana, with its specification, in `amm/` |

## What it does

Run with no arguments, `rattlesol` finds the Solana cluster. It will

1. resolve the cluster's entrypoints,
2. connect to each one over TCP on its gossip port and run the IP echo handshake,
3. learn its own public address and the cluster's shred version, which every gossip message it sends must carry.

```
$ rattlesol
rattlesol: entrypoint entrypoint.mainnet-beta.solana.com is 34.83.231.102:8001
rattlesol: entrypoint entrypoint2.mainnet-beta.solana.com is 67.213.115.9:8001
rattlesol: entrypoint entrypoint3.mainnet-beta.solana.com is 64.130.33.184:8001
rattlesol: our public address is 203.0.113.7
rattlesol: cluster shred version is 50093
```

All of it (SHA-256, SHA-512, the bounds-checked wire format, the handshake) is Rattle. Joining gossip, following the chain, replay and voting are the next stages: see [Limits and roadmap](#limits-and-roadmap).

## Install

**Build it.** Rattle's compiler is built from source on Linux x86-64 (4-6 hours on 12 cores with 32 GiB of memory), and it emits x86-64 Linux executables.

```sh
git clone git@github.com:RattleSolana/Rattle-Solana-Client.git
cd Rattle-Solana-Client
scripts/setup.sh                 # fetches Rattle into refs/, and prints how to bootstrap it
scripts/build-unproved.sh        # fast build, no proofs: build/rattlesol
bazel build //client:rattlesol   # full build: every module is proved memory safe, or the build fails
./build/rattlesol                # finds mainnet-beta
```

`--cluster testnet` and `--cluster devnet` work the same way.

```
usage: rattlesol [options]
  --cluster NAME      mainnet (default), testnet or devnet
  --entrypoint HOST   gossip entrypoint (host or host:port; repeatable)
```

**Without a Rattle toolchain**, `scripts/rust-check.sh` compiles the same modules with stock Rust and runs their tests. That checks the logic. It is not a Rattle build and proves nothing.

## How it works

### Rattle, in its Rust dialect

Each crate root says `#![dialect(Rust)]`. In this dialect Rattle proves the code memory safe with no hand-written proofs: an overflow or an out-of-bounds index aborts instead of corrupting memory, and the borrow checker, MIR semantics and verified backends see ordinary Rattle. Modules move to plain Rattle, with `requires` and `ensures` contracts written in AnTT, as their specifications are written.

### Reading bytes from strangers

Everything a node parses arrives from strangers on the internet, so `lib/Solana/Wire.rt` never indexes out of bounds or overflows. Reads past the end yield zero, every advance goes through `adv`, which returns the sticky sentinel `BAD` once a message turns out to be truncated, and lengths taken from the wire are compared against the buffer before any arithmetic is done with them.

### Two crates

| Crate | Root | Contents |
|---|---|---|
| `lib` | `lib/Lib.rt` | `Crypto`, `Solana`, `Net`, `Encoding` and the system helpers |
| `rattlesol` | `client/Main.rt` | The executable |

`lib/Lib.rt` lists the modules that are compiled, and `lib/Crypto.rt` and `lib/Solana.rt` list those of their folders.

## Rattle AMM

Rattle AMM is a token exchange and launchpad program for Solana. Each pool holds two tokens and prices swaps on a constant product: the product of the two reserves never decreases. Liquidity providers receive LP tokens for their share of a pool and burn them to withdraw. A launch opens a pool on a curve from its first trade, so a new token's supply goes straight into the pool.

### Instructions

| Tag | Instruction and arguments | Accounts |
|---|---|---|
| 0 | **OpenPool** `bump, fee` | pool (signer), authority, mints, vaults, LP mint, programs |
| 1 | **Deposit** `maxA, maxB, minShares` | user, pool, authority, mints, vaults, the user's token accounts, LP mint, the user's LP account, programs |
| 2 | **Swap** `direction, amountIn, minOut` | user, pool, authority, mints, vaults, the user's token accounts, programs |
| 3 | **Withdraw** `shares, minA, minB` | as Deposit |
| 4 | **OpenCurve** `bump, fee, virtualB, amountA` | as OpenPool without the LP mint, then the creator (signer) and their token account |

The pool authority is the program-derived address with seeds `["auth", pool, bump]`, and only it can mint the pool's LP token.

### Safety rules

- **Vaults** are token accounts owned by the pool authority, empty when opened, with no delegate or close authority.
- **Token-2022 mints** are refused if they have transfer fees, transfer hooks, permanent delegates, default-frozen accounts, pausing or unknown extensions, any of which could put vault balances out of sync.
- **Accounts** must be distinct, and the mints, vaults, LP mint and authority must match the pool's record.
- **Deposits**: the scarcer side sets the shares, and the depositor pays their cost rounded up.
- **The first deposit** computes √(a·b) without overflow, and the pool keeps 1,000 shares permanently.
- **Opening a pool** needs the pool account's own signature, and decimals are read from the mints, never from the instruction.

### The specification

The specification in `amm/AmmSpec` states the program's guarantees:

- **Swap**: the output equals the constant-product formula's and meets the trader's minimum, the reserve product never decreases, and the output reserve stays positive.
- **Deposit**: the shares match the formula, each payment is rounded up and within the stated maximum, and no reserve's amount per share decreases.
- **Withdraw**: each payout is rounded down and within its reserve, both reserves stay positive, the 1,000 locked shares stay in the pool, and the value of each remaining share never decreases.

| Folder | Contents |
|---|---|
| `amm/RattleAMM/` | The program: instructions, the pool formulas, and the checks on accounts and mints |
| `amm/AmmSpec/` | The specification of the program and its formulas |
| `amm/AmmProofs/` | The proofs that the program meets its specification |
| `amm/RefProgs/`, `amm/Refine*.rt` | The refinement from the program's source to its compiled form |
| `amm/verification/` | Checks of the program's builds |

## Repository map

| Path | Contents |
|---|---|
| `client/` | The node: `Main.rt`, and the tiles for gossip, blocks, turbine, repair, replay, voting and the TPU |
| `lib/Crypto/` | Hashes and signatures: SHA-256, SHA-512, Ed25519, BLAKE3, Keccak, BN254, BLS12-381, Reed-Solomon and more |
| `lib/Solana/` | The protocol: wire format, gossip, CRDS, shreds, entries, blocks, transactions, snapshots, the bank, the sBPF VM, voting |
| `lib/Net/` | DNS, UDP, QUIC, TLS, HTTP, io_uring and XDP |
| `lib/Encoding/` | Base58, Base64, hex, JSON, protobuf, tar, zstd |
| `amm/` | Rattle AMM: the program, its specification and proofs |
| `docs/` | Architecture, building, roadmap, writing modules, verification |
| `scripts/` | Setup, build and check scripts |

## Limits and roadmap

| Stage | Goal | State |
|---|---|---|
| **M0** | Find the cluster: entrypoints, IP echo, shred version | ✅ Done |
| **M1** | Build with the Rattle compiler, prove every module memory safe | Next |
| **M2** | Join mainnet gossip and check the signature on every record | Ed25519, CRDS, gossip |
| **M3** | Verify real mainnet blocks | Shreds, Reed-Solomon, entries, PoH |
| **M4** | Replay mainnet from a snapshot to the leaders' bank hashes | Snapshots, transactions, bank, sBPF VM |
| **M5** | Vote | Tower, vote transactions, QUIC |

Rattle itself is a research preview and not security audited. Do not run the client with keys or funds.

## License

Apache-2.0: see [LICENSE](LICENSE). Some files in `client/` and `lib/` are under the MIT license in [THIRD_PARTY_LICENSE](THIRD_PARTY_LICENSE). `amm/` is under Apache-2.0, and its attribution notices are in [amm/NOTICE](amm/NOTICE).

Rattle Client is not affiliated with or endorsed by Anthropic, Solana Labs or the Solana Foundation.
