import { plan } from "./chances.pure.js";
import { finish } from "./odds_history.pure.js";
import {
  boundedWasm,
  type Host,
  type Row,
  type Step,
} from "./bounded-ratings.ts";

type Checkpoint = { after: string | null };

export async function step(db: Host, state: unknown): Promise<Step> {
  if (!Number.isSafeInteger(db.seed)) {
    throw new Error("historical odds needs the computation seed");
  }
  const checkpoint = (state ?? { after: null }) as Checkpoint;
  const after = checkpoint.after === null
    ? ""
    : `WHERE value->>'id' > '${checkpoint.after.replaceAll("'", "''")}'`;
  const [row] = await db.query(`SELECT value->>'id' AS id, value->>'day' AS day,
    value->>'captured_at' AS captured_at, value->>'payload' AS payload
    FROM duckstream_private.result_requests ${after} ORDER BY id LIMIT 1`);
  if (!row) return { checkpoint, writes: {}, done: true };
  const request = {
    day: String(row.day),
    captured_at: String(row.captured_at),
    payload: String(row.payload),
  };
  const jobs = plan(JSON.parse(request.payload), db.seed);
  if (jobs.length !== 1) {
    throw new Error("historical odds request must plan one job");
  }
  const response = await boundedWasm(db, jobs[0].input);
  const writes = finish({ requests: [request] }, [response]) as Record<
    string,
    Row[]
  >;
  if (
    new TextEncoder().encode(JSON.stringify(writes)).length > 2 * 1024 * 1024
  ) {
    throw new Error("historical odds output exceeds bounded write capacity");
  }
  return { checkpoint: { after: String(row.id) }, writes, done: false };
}
