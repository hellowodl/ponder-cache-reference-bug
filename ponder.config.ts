import { createConfig } from "ponder";

import { CacheReferenceReproAbi } from "./abis/CacheReferenceReproAbi";

const address = process.env.CONTRACT_ADDRESS as `0x${string}` | undefined;

if (!address) throw new Error("CONTRACT_ADDRESS is required (use `bun run repro`)");

export default createConfig({
  database: {
    kind: "pglite",
    directory: ".ponder/pglite",
  },
  chains: {
    anvil: {
      id: 31_337,
      rpc: process.env.PONDER_RPC_URL ?? "http://127.0.0.1:8545",
      pollingInterval: 100,
    },
  },
  contracts: {
    CacheReferenceRepro: {
      chain: "anvil",
      abi: CacheReferenceReproAbi,
      address,
      startBlock: 1,
    },
  },
});
