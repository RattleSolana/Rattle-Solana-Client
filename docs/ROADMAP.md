# Roadmap

Each stage needs the ones before it, and is done only when its check passes on mainnet.

## M0: find the cluster ✅

- **Modules:** `Crypto/Sha256`, `Crypto/Sha512`, `Solana/Wire`, `ip_echo` in `Solana/Gossip`, finding the cluster in `client/Main`
- **Done when:** `rattlesol` prints our public address and mainnet's shred version. Passes with stock Rust (`scripts/rust-check.sh`).

## M1: build with Rattle

- **Work:** build `//client:rattlesol` with the Rattle compiler, and fix what it rejects
- **Done when:** `bazel build //client:rattlesol` succeeds, so every compiled module is proved memory safe, and the binary passes M0's check

## M2: join gossip

- **Modules:** `Crypto/Ed25519`, `Solana/Crds`, the rest of `Solana/Gossip`, `Net/Udp`, `Fast`, `Fmt`, `Ipc`, and the tiles `NetTiles`, `VerifyTile`, `GossipTile`, `Directory`, `Dashboard`
- **Done when:** a run on mainnet discovers thousands of nodes, checks the signature on every record (zero bad records believed), and answers pings. A screenshot of the dashboard goes in `docs/`.

## M3: verify blocks

- **Modules:** `Solana/Shred`, `Solana/Turbine`, `Solana/Repair`, `Crypto/ReedSolomon`, `Solana/Entry`, `Solana/Block`, and `TurbineTile`, `FollowTile`, `BlockTile`, `RepairTile`, `RunBlock`
- **Done when:** the node follows mainnet and checks each block's shreds, the leader's signature, the proof of history and every transaction signature. A record of the run goes in `docs/runs/`.

## M4: replay the chain

- **Modules:** `Encoding/*`, `Solana/Snapshot`, `Solana/Accounts`, `Solana/Transaction`, `Solana/Bank`, `Solana/Native`, `Solana/LtHash`, `Solana/Sbpf*`, the rest of `Crypto/*`, and `RunSnapshot`, `RunReplay`, `RunTx`, `RunProgram`, `Parallel`
- **Done when:** from a mainnet snapshot, replay reaches the bank hash the leader signed, block after block, through the turn of an epoch. A record of the run, with a script that checks it, goes in `docs/runs/`.

## M5: vote

- **Modules:** `Solana/Voter`, `Solana/Vote*`, `Solana/Alpenglow`, `Net/Quic`, `Net/Tls`, and `RunVote`, `RunQuic`, `TpuTile`
- **Done when:** the node votes on mainnet from its own replay, and its votes land on chain.

## After that

- Move modules from the Rust dialect to plain Rattle with functional contracts, starting with the parsers in `Solana/Wire`, `Solana/Crds` and `Solana/Shred`, where input comes from strangers.
- The fast paths: XDP and io_uring, once Rattle's standard library has `mmap`.
