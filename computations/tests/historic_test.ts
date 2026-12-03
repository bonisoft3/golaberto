import { assert, assertEquals, assertRejects } from "@std/assert";
import { runWasm } from "@mecha/compute/wasi.ts";
import {
  advanceHistoric,
  type HistoricalRating,
  initialHistoric,
  type SpiRating,
} from "../../duckstream/historic.ts";

const wasm = await WebAssembly.compile(
  await Deno.readFile(new URL("../golaberto-odds.wasm", import.meta.url)),
);
const call = (op: string, request: unknown) =>
  JSON.parse(
    new TextDecoder().decode(
      runWasm(
        wasm,
        new TextEncoder().encode(JSON.stringify({ op, request })),
        "golaberto-odds",
      ),
    ),
  );

const ratings = Array.from(
  { length: 12 },
  (_, i) => ({ id: i + 1, offense: 0, defense: 0, team: 0 }),
);
const game = (home: number, day: number, n: number) => ({
  phase_id: 1,
  home_id: home,
  away_id: home + 1,
  home_score: n % 3,
  away_score: n % 2,
  timestamp: day * 86400,
  length: 1,
  advantage: 0.16,
});

Deno.test("historic checkpoints fit once per played UTC day and preserve eligible priors", async () => {
  const games = [
    ...Array.from({ length: 10 }, (_, i) => game(i + 1, i, i)),
    ...Array.from(
      { length: 60 },
      (_, i) => ({
        ...game(i % 8 + 1, 1460 + Math.floor(i / 3), i),
        timestamp: (1460 + Math.floor(i / 3)) * 86400 + (i % 3) * 3600,
      }),
    ),
  ];
  const rows: HistoricalRating[] = [];
  let checkpoint = initialHistoric(ratings);
  let fits = 0;
  let previous: Record<string, SpiRating | null> | undefined;
  for (let ordinal = 12; ordinal < games.length; ordinal += 3) {
    const step = await advanceHistoric(checkpoint, {
      ordinal,
      timestamp: games[ordinal].timestamp,
      last: ordinal === games.length - 1,
    }, (window, priors) => {
      assertEquals(window.throughOrdinal, ordinal);
      assertEquals(
        window.minimumTimestamp,
        games[ordinal].timestamp - 4 * 365 * 86400,
      );
      if (previous) {
        assertEquals(
          priors,
          ratings.map(({ id }) => {
            const rating = previous![id];
            return {
              id,
              offense: rating?.Offense ?? 0,
              defense: rating?.Defense ?? 0,
              team: rating?.Team ?? 0,
            };
          }),
        );
      }
      fits++;
      previous = call("spi", {
        games: games.filter((g, i) =>
          i <= window.throughOrdinal && g.timestamp >= window.minimumTimestamp
        ),
        ratings: priors,
        phases_to_eval: [],
      });
      return Promise.resolve(previous!);
    });
    assert(step.rows.length <= ratings.length);
    rows.push(...step.rows);
    checkpoint = JSON.parse(JSON.stringify(step.checkpoint));
  }
  assertEquals(fits, 20);
  assert(checkpoint.complete);
  assert(checkpoint.ratings.some((r) => r.offense === 0 && r.defense === 0));
  assertEquals(
    new Set(rows.map((r) => `${r.team_id}:${r.measure_date}`)).size,
    rows.length,
  );
});

Deno.test("historic includes games at the exact four-year fit boundary", async () => {
  const games = [game(1, 0, 1), game(2, 1460, 2)];
  const result = await advanceHistoric(initialHistoric(ratings), {
    ordinal: 1,
    timestamp: games[1].timestamp,
    last: true,
  }, (window, priors) => {
    assertEquals(window, { minimumTimestamp: 0, throughOrdinal: 1 });
    return Promise.resolve(
      call("spi", { games, ratings: priors, phases_to_eval: [] }),
    );
  });
  assertEquals(
    result.rows,
    call("historic", { games, ratings, phases_to_eval: [] }),
  );
  const only = await advanceHistoric(
    initialHistoric(ratings),
    { ordinal: 0, timestamp: 0, last: true },
    (_window, priors) =>
      Promise.resolve(
        call("spi", {
          games: games.slice(0, 1),
          ratings: priors,
          phases_to_eval: [],
        }),
      ),
  );
  assertEquals(
    only.rows,
    call("historic", { games: games.slice(0, 1), ratings, phases_to_eval: [] }),
  );
});

Deno.test("a failed historic fit leaves the prior checkpoint reusable", async () => {
  const checkpoint = initialHistoric(ratings);
  const saved = structuredClone(checkpoint);
  await assertRejects(
    () =>
      advanceHistoric(
        checkpoint,
        { ordinal: 0, timestamp: 0, last: true },
        (_window, priors) => {
          priors[0].offense = 99;
          return Promise.reject(new Error("fit failed"));
        },
      ),
    Error,
    "fit failed",
  );
  assertEquals(checkpoint, saved);
  await assertRejects(
    () =>
      advanceHistoric(
        checkpoint,
        { ordinal: 0, timestamp: 0, last: true },
        () => Promise.resolve({} as Record<string, SpiRating | null>),
      ),
    Error,
    "different historic team IDs",
  );
  assertEquals(checkpoint, saved);
});

Deno.test("an archive-sized team table produces one bounded checkpoint batch", async () => {
  const teams = Array.from(
    { length: 3426 },
    (_, i) => ({ id: i + 1, offense: 0, defense: 0, team: 0 }),
  );
  const games = Array.from(
    { length: teams.length / 2 },
    (_, i) => game(i * 2 + 1, 0, i),
  );
  const result = await advanceHistoric(
    initialHistoric(teams),
    { ordinal: games.length - 1, timestamp: 0, last: true },
    (_window, priors) =>
      Promise.resolve(
        call("spi", { games, ratings: priors, phases_to_eval: [] }),
      ),
  );
  assertEquals(result.rows.length, teams.length);
  assertEquals(result.checkpoint.ratings.length, teams.length);
  assertEquals(
    result.rows,
    call("historic", { games, ratings: teams, phases_to_eval: [] }),
  );
  assert(new TextEncoder().encode(JSON.stringify(result)).length < 1024 * 1024);
});

Deno.test("historic continuation rejects same-day refits and appends after completion", async () => {
  const saved = initialHistoric(ratings);
  const first = await advanceHistoric(saved, {
    ordinal: 7,
    timestamp: 1,
    last: false,
  }, (_window, priors) =>
    Promise.resolve(
      Object.fromEntries(priors.map((r) => [r.id, null])),
    ));
  const unused = () => Promise.reject(new Error("unexpected fit"));
  for (
    const day of [
      { ordinal: 7, timestamp: 86400, last: false },
      { ordinal: 8, timestamp: 86399, last: false },
      { ordinal: 8, timestamp: 0, last: false },
    ]
  ) {
    await assertRejects(
      () => advanceHistoric(first.checkpoint, day, unused),
      Error,
      "ordinal order",
    );
  }
  await assertRejects(
    () =>
      advanceHistoric({ ...first.checkpoint, complete: true }, {
        ordinal: 8,
        timestamp: 86400,
        last: true,
      }, unused),
    Error,
    "ordinal order",
  );
});
