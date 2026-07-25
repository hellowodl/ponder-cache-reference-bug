# Ponder live cache-row reproduction

Minimal reproduction for Ponder 0.17.1 returning a live copy-on-write view from
`db.find()`. Both a same-primary-key upsert and `db.update()` mutate the backing
in-memory cache row, so the previously returned row changes underneath the caller.

## Run

Requires Bun, Foundry (`anvil`, `cast`, `forge`), and `jq`.

Run the reproduction under both Node.js and Bun:

```sh
bun run repro
```

Or run one runtime individually:

```sh
bun run repro:node
bun run repro:bun
```

Each reproduction:

1. starts Anvil on port 8545;
2. deploys `contracts/CacheReferenceRepro.sol`, whose constructor emits values
   `50` and `100` in the same block;
3. starts `ponder dev --disable-ui` against an explicit PGlite database;
4. reads two rows with `db.find()`, writes one with a same-primary-key upsert and
   the other with `db.update()`, then verifies that both previously returned rows
   changed; and
5. prints the proof and shuts both processes down.

Expected proof:

```text
[repro] onConflictDoUpdate: previous before=50; previous after=100
[repro] db.update: previous before=50; previous after=100
REPRO_PASS: both writes mutate the row previously returned by db.find()
```

Use `ANVIL_PORT` or `PONDER_PORT` to override either default port.

The spread snapshot used by the application fix is deliberately absent. Adding
`const snapshot = { ...previous }` before either write leaves `snapshot.value`
at `50`, while the Ponder-provided `previous.value` changes to `100`.
