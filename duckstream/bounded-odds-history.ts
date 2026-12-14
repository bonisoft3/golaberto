import { finish, plan } from "./odds_history.pure.js";
import {
  boundedWasm,
  bytes,
  type Host,
  literal,
  type Row,
  type Step,
} from "./bounded-ratings.ts";

type CompactResponse = {
  team_odds: Record<string, { Pos: number[] }>;
  impossible: Record<string, number[]>;
};
type Checkpoint = {
  after: string | null;
  finish?: {
    id: string;
    cursor: number;
    output: CompactResponse;
  };
};

const CHECKPOINT_BYTES = 4 * 1024 * 1024;
const PAGE_BYTES = 512 * 1024;

const compact = (output: unknown): CompactResponse => {
  const response = output as {
    team_odds?: Record<string, { Pos: number[] }>;
    rare_position_estimates?: Record<
      string,
      Record<string, { reachability?: string }>
    >;
  };
  const team_odds = Object.fromEntries(
    Object.entries(response.team_odds ?? {}).map(([id, value]) => [
      id,
      { Pos: value.Pos },
    ]),
  );
  const impossible: Record<string, number[]> = {};
  for (
    const [id, positions] of Object.entries(
      response.rare_position_estimates ?? {},
    )
  ) {
    const indices = Object.entries(positions)
      .filter(([, value]) => value?.reachability === "impossible")
      .map(([pos]) => Number(pos))
      .filter((pos) => Number.isInteger(pos) && pos >= 0);
    if (indices.length) impossible[id] = indices;
  }
  return { team_odds, impossible };
};

const expand = (output: CompactResponse) => ({
  team_odds: output.team_odds,
  rare_position_estimates: Object.fromEntries(
    Object.entries(output.impossible).map(([id, indices]) => [
      id,
      Object.fromEntries(
        indices.map((pos) => [pos, { reachability: "impossible" }]),
      ),
    ]),
  ),
});

export async function step(db: Host, state: unknown): Promise<Step> {
  if (!Number.isSafeInteger(db.seed)) {
    throw new Error("historical odds needs the computation seed");
  }
  const checkpoint = (state ?? { after: null }) as Checkpoint;
  const where = checkpoint.finish !== undefined
    ? `WHERE value->>'id' = ${literal(checkpoint.finish.id)}`
    : checkpoint.after === null
    ? ""
    : `WHERE value->>'id' > ${literal(checkpoint.after)}`;
  const [row] = await db.query(`SELECT value->>'id' AS id, value->>'day' AS day,
    value->>'captured_at' AS captured_at, value->>'payload' AS payload
    FROM duckstream_private.result_requests ${where} ORDER BY id LIMIT 1`);
  if (!row) {
    if (checkpoint.finish !== undefined) {
      throw new Error("unfinished historical odds request is missing");
    }
    return { checkpoint: { after: checkpoint.after }, writes: {}, done: true };
  }
  const request = {
    day: String(row.day),
    captured_at: String(row.captured_at),
    payload: String(row.payload),
  };
  let response: unknown;
  let compactOutput: CompactResponse;
  let cursor = 0;
  if (checkpoint.finish !== undefined) {
    cursor = checkpoint.finish.cursor;
    compactOutput = checkpoint.finish.output;
    response = expand(compactOutput);
  } else {
    const jobs = plan({ requests: [request] }, db.seed);
    if (jobs.length !== 1) {
      throw new Error("historical odds request must plan one job");
    }
    response = await boundedWasm(db, jobs[0].input, jobs[0].select);
    compactOutput = compact(response);
  }
  const slice: Row[] = [];
  let size = bytes({ odds_history_result: [] });
  let next = cursor;
  let complete = true;
  finish(
    { requests: [request] },
    [response],
    (rowOut: Row) => {
      const cost = bytes(rowOut) + (slice.length ? 1 : 0);
      if (size + cost > PAGE_BYTES) {
        if (slice.length === 0) {
          throw new Error("historical odds row exceeds bounded page capacity");
        }
        complete = false;
        return false;
      }
      slice.push(rowOut);
      size += cost;
      next++;
    },
    cursor,
  );
  const nextCheckpoint: Checkpoint = complete
    ? { after: String(row.id) }
    : {
      after: checkpoint.after,
      finish: {
        id: String(row.id),
        cursor: next,
        output: compactOutput,
      },
    };
  if (bytes(nextCheckpoint) > CHECKPOINT_BYTES) {
    throw new Error("historical odds result exceeds bounded checkpoint capacity");
  }
  return {
    checkpoint: nextCheckpoint,
    writes: { odds_history_result: slice },
    done: false,
  };
}
