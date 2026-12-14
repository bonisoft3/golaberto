import { assert, assertEquals, assertThrows } from "@std/assert";
import { runWasm } from "@mecha/compute/wasi.ts";
import { runBounded, sorted } from "../duckstream/bounded-test.ts";
import { step } from "../duckstream/bounded-odds-history.ts";
import { finish, plan } from "../computations/odds_history.js";

const input = {
  requests: [{
    day: "2026-11-12",
    captured_at: "2026-11-13T00:00:00Z",
    payload: JSON.stringify({
      groups: [{
        id: "g",
        live: true,
        sort: "pt",
        bonus_points: 0,
        bonus_points_threshold: 0,
        win: 3,
        draw: 1,
        loss: 0,
      }],
      members: [
        { group_id: "g", team_id: "a", add_sub: 0, bias: 0 },
        { group_id: "g", team_id: "b", add_sub: 0, bias: 0 },
      ],
      games: [{
        group_id: "g",
        id: "match",
        home_id: "a",
        away_id: "b",
        home_field: "left",
        played: true,
        home_score: 1,
        away_score: 0,
        home_off: null,
        home_def: null,
        away_off: null,
        away_def: null,
      }],
      zones: [],
    }),
  }],
};

Deno.test("a played match day publishes exact vectors using the production WASM model", async () => {
  const module = await WebAssembly.compile(
    await Deno.readFile(
      new URL("../computations/golaberto-odds.wasm", import.meta.url),
    ),
  );
  const responses = plan(input, 42).map((
    job: { wasm: string; input: unknown },
  ) =>
    JSON.parse(
      new TextDecoder().decode(
        runWasm(
          module,
          new TextEncoder().encode(JSON.stringify(job.input)),
          job.wasm,
        ),
      ),
    )
  );
  assertEquals(
    finish(input, responses).odds_history_result.map((
      { id, percent, impossible }: { id: string; percent: number; impossible: boolean },
    ) => [id, percent, impossible]),
    [
      ["g:a:2026-11-12:1", 100, false],
      ["g:a:2026-11-12:2", 0, true],
      ["g:b:2026-11-12:1", 0, true],
      ["g:b:2026-11-12:2", 100, false],
    ],
  );
});

Deno.test("historical calculations preserve tiny chances and require proof to rule out a position", () => {
	const team_odds = { 1: { Pos: [1e-25, 100] }, 2: { Pos: [0, 100] } };
	for (const reachability of ["reachable", "undecided", undefined]) {
		const rare_position_estimates = reachability && {
			1: { 0: { reachability: "reachable" } },
			2: { 0: { reachability } },
		};
		const { odds_history_result } = finish(input, [{ team_odds, rare_position_estimates }]);
		assertEquals(odds_history_result.map((
			{ percent, impossible }: { percent: number; impossible: boolean },
		) => [percent, impossible]), [
			[1e-25, false], [100, false], [0, false], [100, false],
		]);
	}
});

Deno.test("incomplete historical probability vectors fail before publication", () => {
  assertThrows(
    () => finish(input, []),
    Error,
    "missing historical odds response",
  );
  assertThrows(
    () => finish(input, [{ team_odds: { "1": { Pos: [100] } } }]),
    Error,
    "invalid historical probabilities",
  );
  assertEquals(finish({ requests: [] }, []).odds_history_result, []);
});

Deno.test({
  name: "bounded historical odds preserve each captured day across checkpoints",
  sanitizeOps: false,
  sanitizeResources: false,
  fn: async () => {
    const requests = [
      { ...input.requests[0], id: "g:2026-11-13", day: "2026-11-13" },
      { ...input.requests[0], id: "g:2026-11-12" },
    ];
    const result = await runBounded(
      step,
      { requests },
      ["odds_history_result"],
      42,
    );
    assertEquals(result.jobs, 2);
    assertEquals(result.steps, 3);
    assertEquals(
      result.out.odds_history_result.map(({ id, percent, impossible }) => [id, percent, impossible]),
      [
        ["g:a:2026-11-12:1", 100, false],
        ["g:a:2026-11-12:2", 0, true],
        ["g:a:2026-11-13:1", 100, false],
        ["g:a:2026-11-13:2", 0, true],
        ["g:b:2026-11-12:1", 0, true],
        ["g:b:2026-11-12:2", 100, false],
        ["g:b:2026-11-13:1", 0, true],
        ["g:b:2026-11-13:2", 100, false],
      ],
    );
  },
});

Deno.test({
  name: "bounded historical odds page large cup groups exceeding 2 MiB across finish checkpoints",
  sanitizeOps: false,
  sanitizeResources: false,
  fn: async () => {
    const teamCount = 218;
    const groupId = "a0400000-0000-4000-8000-00000000412f";
    const members = Array.from({ length: teamCount }, (_, i) => ({
      group_id: groupId,
      team_id: `a0700000-0000-4000-8000-${String(i + 1).padStart(12, "0")}`,
      add_sub: 0,
      bias: 0,
    }));
    const games = Array.from({ length: teamCount - 1 }, (_, i) => ({
      group_id: groupId,
      id: `a0900000-0000-4000-8000-${String(i + 1).padStart(12, "0")}`,
      home_id: members[i].team_id,
      away_id: members[i + 1].team_id,
      home_field: "left",
      played: true,
      home_score: 1,
      away_score: 0,
      home_off: 1.4,
      home_def: 1.1,
      away_off: 1.2,
      away_def: 1.3,
    }));
    const payload = JSON.stringify({
      groups: [{
        id: groupId,
        live: true,
        sort: "pt,w,gd,gf,gp,g_away,name",
        bonus_points: 0,
        bonus_points_threshold: 0,
        win: 3,
        draw: 1,
        loss: 0,
      }],
      members,
      games,
      zones: [],
    });
    const requests = [{
      id: `${groupId}:2026-05-31`,
      day: "2026-05-31",
      captured_at: "2026-12-08T20:12:01Z",
      payload,
    }];
    const module = await WebAssembly.compile(
      await Deno.readFile(
        new URL("../computations/golaberto-odds.wasm", import.meta.url),
      ),
    );
    const planned = plan({ requests }, 42);
    assertEquals(planned[0].select, [
      "team_odds",
      ["rare_position_estimates", null, null, "reachability"],
    ]);
    const responses = planned.map((
      job: { wasm: string; input: unknown },
    ) =>
      JSON.parse(
        new TextDecoder().decode(
          runWasm(
            module,
            new TextEncoder().encode(JSON.stringify(job.input)),
            job.wasm,
          ),
        ),
      )
    );
    const expected = sorted(finish({ requests }, responses));
    const result = await runBounded(
      step,
      { requests },
      ["odds_history_result"],
      42,
    );
    assertEquals(result.jobs, 1);
    assert(result.steps > 10);
    assertEquals(result.out.odds_history_result.length, teamCount * teamCount);
    assertEquals(result.out, expected);
    assert(
      result.out.odds_history_result.slice(-teamCount).some((row) =>
        row.impossible === true
      ),
    );
    assert(
      new TextEncoder().encode(JSON.stringify(result.out)).length >
        2 * 1024 * 1024,
    );
  },
});
