import { onchainTable } from "ponder";

// Both events share a block timestamp, so the second write targets the same row.
export const upsertValue = onchainTable("upsert_value", (t) => ({
  timestamp: t.bigint().primaryKey(),
  value: t.bigint().notNull(),
}));

export const updateValue = onchainTable("update_value", (t) => ({
  timestamp: t.bigint().primaryKey(),
  value: t.bigint().notNull(),
}));
