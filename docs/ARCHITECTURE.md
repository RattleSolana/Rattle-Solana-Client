# Architecture

Rattle Client is two crates: `lib`, the protocol and everything under it, and `rattlesol`, the node. This page describes the whole design. Which stages are complete is in [ROADMAP.md](ROADMAP.md).

## The crates

| Crate | Root | Bazel target |
|---|---|---|
| `lib` | `lib/Lib.rt` | `//lib` |
| `rattlesol` | `client/Main.rt` | `//client:rattlesol` |

`lib/Lib.rt` lists the modules that are compiled, and `lib/Crypto.rt` and `lib/Solana.rt` list those of their folders. Both crates use Rattle's Rust dialect for now (see [WRITING-MODULES.md](WRITING-MODULES.md)).

## The library

| Folder | For |
|---|---|
| `lib/Crypto/` | Hashes (SHA-256, SHA-512, BLAKE3, Keccak, SipHash, xxHash), signatures (Ed25519, secp256k1, P-256, BLS12-381), the curves behind the native programs (BN254, X25519), Reed-Solomon erasure codes, AES and ChaCha for QUIC |
| `lib/Solana/` | The protocol: `Wire` (bounds-checked bincode), `Gossip` and `Crds`, `Shred`, `Turbine` and `Repair`, `Entry` and `Block`, `Transaction`, `Snapshot`, `Accounts` and `Bank`, `Native` (the built-in programs), `Sbpf` (the virtual machine), and voting |
| `lib/Net/` | DNS, UDP, QUIC with TLS 1.3, HTTP, and the fast paths io_uring and XDP |
| `lib/Encoding/` | Base58, Base64, hex, JSON, protobuf, tar, Zstandard |
| `lib/` (top level) | System calls, shared-memory rings (`Ipc`), formatting, counters |

## How data moves through a node

1. **Find the cluster.** Resolve the entrypoints, and ask each one with the IP echo handshake for our public address and the cluster's shred version.
2. **Gossip.** Send signed pull requests carrying our contact info and a bloom filter of the records we hold, answer ping challenges, and take in the cluster's records: who the nodes are, where they listen, what they run. Every record's Ed25519 signature is checked before it is believed.
3. **Shreds.** Blocks arrive as shreds, relayed through the turbine tree or asked for with repair. Each must sit on a Merkle path to a root that the slot's leader signed. Missing data shreds are recovered with Reed-Solomon.
4. **Blocks.** Shreds become entries. The proof-of-history hash chain, the link to the parent block and every transaction signature are checked.
5. **Replay.** From a snapshot of the accounts, each block's transactions run (the native programs, and on-chain programs in the sBPF virtual machine), and the result must reach the bank hash that the leader signed.
6. **Vote.** From the blocks it has executed and found valid, the node decides what to vote for and sends signed votes to the leaders.

## The node: tiles

The node is a handful of single-purpose processes, called tiles. A supervisor creates the shared memory, forks the tiles, draws the dashboard and checks that every tile is alive. Tiles share nothing but that memory, and pass messages through lock-free rings whose only kernel object is one futex word.

| Tile | Does |
|---|---|
| `Main` | The supervisor: options, finding the cluster, shared memory, forking, the dashboard |
| `NetTiles` | `net-rx` fans datagrams out to the verify tiles; `net-tx` sends what the gossip tile queues |
| `VerifyTile` | The only tiles that run Ed25519: split gossip messages into records, check every signature, forward only what verified |
| `GossipTile` | The protocol state machine: owns the identity key and the record store, answers pings, pulls from peers every 200 ms |
| `Directory` | Publishes the node table to other processes under a seqlock |
| `TurbineTile` | Takes the shreds that arrive through the turbine tree |
| `FollowTile` | Turns shreds into verified blocks |
| `BlockTile`, `RepairTile` | Ask other validators for a slot's shreds, and answer their repair requests |
| `TpuTile` | Takes transactions over QUIC from wallets and RPC nodes |
| `HttpTile`, `Export`, `Dashboard` | Summary JSON, Prometheus metrics, and the terminal dashboard |

The subcommands (`RunBlock`, `RunSnapshot`, `RunReplay`, `RunTx`, `RunProgram`, `RunQuic`, `RunVote`) run one stage on its own: fetch and check a block, load a snapshot, replay, apply one transaction, run one program, open one QUIC connection, and vote. `Parallel` spreads a block's transactions across worker processes.
