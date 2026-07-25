import { ponder } from "ponder:registry";
import { updateValue, upsertValue } from "ponder:schema";

ponder.on("CacheReferenceRepro:ValueSet", async ({ event, context }) => {
  const key = { timestamp: event.block.timestamp };
  const previousUpsert = await context.db.find(upsertValue, key);
  const previousUpdate = await context.db.find(updateValue, key);

  if (previousUpsert === null || previousUpdate === null) {
    await context.db.insert(upsertValue).values({
      ...key,
      value: event.args.value,
    });
    await context.db.insert(updateValue).values({
      ...key,
      value: event.args.value,
    });
    console.log(`[repro] seeded both rows with value=${event.args.value}`);
    return;
  }

  const upsertBefore = previousUpsert.value;
  await context.db
    .insert(upsertValue)
    .values({ ...key, value: event.args.value })
    .onConflictDoUpdate({ value: event.args.value });
  const upsertAfter = previousUpsert.value;

  const updateBefore = previousUpdate.value;
  await context.db.update(updateValue, key).set({ value: event.args.value });
  const updateAfter = previousUpdate.value;

  console.log(
    `[repro] onConflictDoUpdate: previous before=${upsertBefore}; previous after=${upsertAfter}`,
  );
  console.log(
    `[repro] db.update: previous before=${updateBefore}; previous after=${updateAfter}`,
  );

  if (
    upsertBefore === 50n &&
    upsertAfter === 100n &&
    updateBefore === 50n &&
    updateAfter === 100n
  ) {
    console.log("REPRO_PASS: both writes mutate the row previously returned by db.find()");
  } else {
    throw new Error("REPRO_FAIL: expected both previous rows to mutate in place");
  }
});
