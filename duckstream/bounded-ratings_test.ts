import { assert, assertEquals, assertRejects } from "jsr:@std/assert@1.0.8";
import * as teamProgram from "../computations/team_ratings.js";
import * as playerProgram from "../computations/player_ratings.js";
import { inputs } from "../computations/tests/compute.ts";
import { World } from "../computations/tests/world.ts";
import { legacy, runBounded, sorted, wasmJob } from "./bounded-test.ts";
import { boundedRows, boundedWasm, JOB_BYTES } from "./bounded-ratings.ts";
import type { HistoricalRating, SpiRating } from "./historic.ts";
import { step as teamStep } from "./bounded-team-ratings.ts";
import { step as playerStep } from "./bounded-player-ratings.ts";
import { duckdb, readerOf } from "@mecha/compute/main.ts";

async function dailyRatings(data: Parameters<typeof teamProgram.plan>[0]) {
  const jobs = teamProgram.plan(data);
  if (!jobs.length) return sorted(teamProgram.finish(data, []));
  const request = jobs[0].input.request;
  const games = request.games;
  let priors = request.ratings;
  const raw: HistoricalRating[] = [];
  for (let i = 0; i < games.length; i++) {
    const game = games[i];
    if (
      i + 1 < games.length &&
      Math.floor(games[i + 1].timestamp / 86400) ===
        Math.floor(game.timestamp / 86400)
    ) continue;
    if (
      i + 1 < games.length &&
      game.timestamp <= games[0].timestamp + 4 * 52 * 7 * 86400
    ) continue;
    const fit = await wasmJob("golaberto-odds", {
      op: "spi",
      request: {
        games: games.slice(0, i + 1).filter((g: { timestamp: number }) =>
          g.timestamp >= game.timestamp - 1460 * 86400
        ),
        ratings: priors,
        phases_to_eval: [],
      },
    }) as Record<number, SpiRating | null>;
    const day = new Date(game.timestamp * 1000).toISOString().slice(0, 10);
    priors = priors.map(({ id }: { id: number }) => {
      const rating = fit[id];
      if (rating?.Team) {
        raw.push({
          team_id: id,
          measure_date: day,
          off_rating: rating.Offense,
          def_rating: rating.Defense,
          rating: rating.Team,
        });
      }
      return {
        id,
        offense: rating?.Offense ?? 0,
        defense: rating?.Defense ?? 0,
        team: rating?.Team ?? 0,
      };
    });
  }
  return sorted(teamProgram.finish(data, [raw]));
}

for (
  const [concurrency, maxJobs] of [[1, 1], [1, 64], [2, 64], [8, 64]] as const
) {
  Deno.test({
    name:
      `bounded split ratings preserve complete archive outputs across durable checkpoints (concurrency=${concurrency}, maxJobs=${maxJobs})`,
    sanitizeOps: false,
    sanitizeResources: false,
    fn: async () => {
      const world = new World();
      const baseLake = await world.lake();
      const teamInputs = await inputs(teamProgram.queries, baseLake);
      for (const rows of Object.values(teamInputs)) rows.reverse();
      const expectedTeam = await dailyRatings(teamInputs);
      const actualTeam = await runBounded(
        teamStep,
        teamInputs,
        ["team_rating", "rating_publication"],
        17,
        concurrency,
        maxJobs,
      );
      assertEquals(actualTeam.out, expectedTeam);

      const ratedLake = await world.lake({
        team_rating: actualTeam.out.team_rating.map((r) => ({
          ...r,
          offense: `${r.offense}`,
          defense: `${r.defense}`,
          rating: `${r.rating}`,
        })),
      });
      const playerInputs = await inputs(playerProgram.queries, ratedLake);
      for (const rows of Object.values(playerInputs)) rows.reverse();
      const expectedPlayer = sorted(await legacy(playerProgram, playerInputs));
      const actualPlayer = await runBounded(
        playerStep,
        playerInputs,
        ["player_rating"],
        17,
        concurrency,
        maxJobs,
      );
      assertEquals(actualPlayer.out, expectedPlayer);
      assert(
        actualTeam.jobs >= 2 && actualPlayer.jobs >= 2,
        "historic refits and player slices run as bounded WASM jobs",
      );
    },
  });
}

Deno.test({
  name: "a resumed appearance rates both intervals in the bounded worker as in the planner",
  sanitizeOps: false,
  sanitizeResources: false,
  fn: async () => {
    const ratedOut = async (resumed: boolean) => {
      const world = new World();
      if (resumed) {
        // The latest professional game; the under-20 season is not rated.
        const professional = new Set(
          world.rows.game.filter((g) => g.phase_id === world.phases["2026"])
            .map((g) => g.id),
        );
        Object.assign(world.rows.player_game.findLast((a) =>
          professional.has(a.game_id as string) && a.off_minute === "90"
        )!, {
          off_minute: "30",
          additional_on: "60",
          additional_off: "90",
          red: "true",
        });
      }
      const team = await runBounded(
        teamStep,
        await inputs(teamProgram.queries, await world.lake()),
        ["team_rating", "rating_publication"],
      );
      const rated = await world.lake({
        team_rating: team.out.team_rating.map((r) => ({
          ...r,
          offense: `${r.offense}`,
          defense: `${r.defense}`,
          rating: `${r.rating}`,
        })),
      });
      const playerInputs = await inputs(playerProgram.queries, rated);
      const expected = sorted(await legacy(playerProgram, playerInputs));
      const actual = await runBounded(playerStep, playerInputs, ["player_rating"]);
      assertEquals(actual.out, expected);
      return actual.out;
    };
    assert(
      JSON.stringify(await ratedOut(true)) !== JSON.stringify(await ratedOut(false)),
      "the second interval changes the ratings",
    );
  },
});

Deno.test({
  name:
    "bounded split ratings handle an empty professional archive without WASM",
  sanitizeOps: false,
  sanitizeResources: false,
  fn: async () => {
    const world = new World();
    world.rows.game = [];
    const lake = await world.lake();
    const teamOut = await runBounded(
      teamStep,
      await inputs(teamProgram.queries, lake),
      ["team_rating", "rating_publication"],
    );
    const playerOut = await runBounded(
      playerStep,
      await inputs(playerProgram.queries, lake),
      ["player_rating"],
    );
    assertEquals(teamOut.out, { team_rating: [], rating_publication: [] });
    assertEquals(playerOut.out, { player_rating: [] });
    assertEquals(teamOut.jobs + playerOut.jobs, 0);
  },
});

Deno.test("oversized numerical inputs fail before allocating a WASM instance", async () => {
  let called = false;
  await assertRejects(
    () =>
      boundedWasm({
        query: () => Promise.resolve([]),
        wasmFromQuery: () => {
          throw new Error("unexpected query-backed input");
        },
        wasm: () => {
          called = true;
          return Promise.resolve(null);
        },
      }, { request: "x".repeat(JOB_BYTES) }),
    Error,
    "bounded WASM input capacity",
  );
  assertEquals(called, false);
});

Deno.test("ratings read ordered inputs beyond host row and byte limits", async () => {
  const database = await duckdb();
  const con = await database.connect();
  try {
    const reader = readerOf(con);
    const lengths: number[] = [];
    const query = async (sql: string) => {
      const rows = await reader.query(sql);
      if (
        rows.length > 4096 ||
        new TextEncoder().encode(JSON.stringify(rows)).length > 1024 * 1024
      ) {
        throw new Error("execution query exceeds page limit");
      }
      lengths.push(rows.length);
      return rows;
    };
    const sql =
      "SELECT i::INTEGER AS id,repeat('x',300) AS value FROM range(5000) t(i) ORDER BY i";
    await assertRejects(
      () => query(sql),
      Error,
      "execution query exceeds page limit",
    );
    const rows = await boundedRows({
      query,
      wasm: () => {
        throw new Error("unexpected WASM");
      },
      wasmFromQuery: () => {
        throw new Error("unexpected WASM");
      },
    }, sql);
    assertEquals(rows.length, 5000);
    assert(lengths[0] < 4096 && lengths[0] > 128);
    assertEquals(lengths.at(-1), 0);
    assertEquals(
      rows.map((row) => row.id),
      Array.from({ length: 5000 }, (_, i) => i),
    );
    lengths.length = 0;
    const narrow = await boundedRows({
      query,
      wasm: () => {
        throw new Error("unexpected WASM");
      },
      wasmFromQuery: () => {
        throw new Error("unexpected WASM");
      },
    }, "SELECT i::INTEGER AS id FROM range(5000) t(i) ORDER BY i");
    assertEquals(
      narrow.map((row) => row.id),
      Array.from({ length: 5000 }, (_, i) => i),
    );
    assertEquals(lengths, [4096, 904, 0]);
    lengths.length = 0;
    const wide = await boundedRows(
      {
        query,
        wasm: () => {
          throw new Error("unexpected WASM");
        },
        wasmFromQuery: () => {
          throw new Error("unexpected WASM");
        },
      },
      "SELECT i::INTEGER AS id,repeat('x',600000) AS value FROM range(2) t(i) ORDER BY i",
    );
    assertEquals(wide.map((row) => row.id), [0, 1]);
    assertEquals(lengths, [1, 1, 0]);
  } finally {
    con.closeSync();
    database.closeSync();
  }
});

Deno.test({
  name:
    "staged team ratings preparation preserves timestamp/UUID order and numeric ID mapping",
  sanitizeOps: false,
  sanitizeResources: false,
  fn: async () => {
    const game = {
      home_id: "team-z",
      away_id: "team-a",
      home_score: 2,
      away_score: 1,
      home_aet: null,
      away_aet: null,
      home_field: 0,
      moment: 20,
      date: "2026-04-01 00:00:00",
    };
    const captured = {
      teams: [{ id: "team-z" }, { id: "team-a" }],
      games: [{ ...game, id: "game-z" }, {
        ...game,
        id: "game-a",
      }, { ...game, id: "game-first", moment: 10 }],
    };
    let prepared = false;
    const driver: typeof teamStep = async (db, state) => {
      if ((state as { stage?: string } | null)?.stage === "initialize") {
        assertEquals(
          await db.query(`SELECT ordinal,uuid,home_id,away_id,
          home_score,away_score,home_aet,away_aet FROM ratings_historic_games ORDER BY ordinal`),
          [
            {
              ordinal: 0,
              uuid: "game-first",
              home_id: 2,
              away_id: 1,
              home_score: 2,
              away_score: 1,
              home_aet: null,
              away_aet: null,
            },
            {
              ordinal: 1,
              uuid: "game-a",
              home_id: 2,
              away_id: 1,
              home_score: 2,
              away_score: 1,
              home_aet: null,
              away_aet: null,
            },
            {
              ordinal: 2,
              uuid: "game-z",
              home_id: 2,
              away_id: 1,
              home_score: 2,
              away_score: 1,
              home_aet: null,
              away_aet: null,
            },
          ],
        );
        prepared = true;
        return { checkpoint: { stage: "done" }, writes: {}, done: true };
      }
      return await teamStep(db, state);
    };
    assertEquals((await runBounded(driver, captured, [])).jobs, 0);
    assert(prepared);
    captured.games[0].home_id = "unknown";
    await assertRejects(
      () => runBounded(driver, captured, []),
      Error,
      "unknown home team",
    );
  },
});

Deno.test({
  name:
    "team ratings publish their captured revision only after the last daily fit",
  sanitizeOps: false,
  sanitizeResources: false,
  fn: async () => {
    const day = 86400;
    const game = {
      home_id: "a",
      away_id: "b",
      home_score: 2,
      away_score: 1,
      home_aet: null,
      away_aet: null,
      home_field: 1,
      date: "2026-01-01 00:00:00",
    };
    const data = {
      teams: [{ id: "a" }, { id: "b" }],
      publication: [{ id: "revision", revision: "42" }],
      games: [
        { ...game, id: "warmup", moment: 0 },
        { ...game, id: "first", moment: 1460 * day },
        { ...game, id: "last", moment: 1461 * day },
      ],
    };
    let fitsFinished = false;
    const driver: typeof teamStep = async (db, checkpoint) => {
      const result = await teamStep(db, checkpoint);
      if (result.writes.team_rating?.length) {
        assertEquals(result.writes.rating_publication, undefined);
      }
      if ((result.checkpoint as { stage: string }).stage === "publish") {
        fitsFinished = true;
      }
      if (result.writes.rating_publication) {
        assert(fitsFinished);
        assert(result.done);
      }
      return result;
    };
    const result = await runBounded(driver, data, [
      "team_rating",
      "rating_publication",
    ]);
    assertEquals(result.jobs, 2);
    assertEquals(result.out.rating_publication, data.publication);
    assertEquals(
      [...new Set(result.out.team_rating.map((r) => r.measure_date))].sort(),
      ["1973-12-31", "1974-01-01"],
    );
    const empty = await runBounded(teamStep, { ...data, games: [] }, [
      "team_rating",
      "rating_publication",
    ]);
    assertEquals(empty.jobs, 0);
    assertEquals(empty.out, {
      team_rating: [],
      rating_publication: data.publication,
    });
  },
});
