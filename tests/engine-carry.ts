import assert from "node:assert/strict";
import { compileFunction } from "@bonisoft3/pronto/database-functions.ts";
import { compileMechaReducer, type MechaReducerMachine } from "@bonisoft3/pronto/mecha-reducer.ts";
import { instrument } from "@bonisoft3/omnishell/instrument.ts";
import ses from "@bonisoft3/omnishell/interpreter/vendor/ses.umd.min.js" with { type: "text" };

const digest = async (text: string) => [...new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text)))].map((b) => b.toString(16).padStart(2, "0")).join("");

// The actors step and each carry keep the bytes a live database ran, which a
// release refuses to see changed, and the engines the rules compile to reach it
// by the newest carry; so a rule or compiler edit fails here, not at the release.
Deno.test("the actors step and carries are the released ones and the newest carry holds the current engines", async () => {
  const functions = await Deno.readTextFile(new URL("../migrations/baseline/009_functions.sql", import.meta.url));
  assert.equal(await digest(functions), "56d43b77b0bbe2f31894a8fa2f90f82b6993e6573f595e341e0a4e144736ee64");
  assert.equal(await Deno.readTextFile(new URL("../services/database/migrations/009_functions.sql", import.meta.url)), functions);
  const baseline = await Deno.readTextFile(new URL("../migrations/baseline/063_mecha_actors.sql", import.meta.url));
  assert.equal(await digest(baseline), "edf632b8df2e3017d3ccdd136bd7829dc52e23895c59afa4d794a0cae59fedf1");
  const released = await Deno.readTextFile(new URL("../migrations/20261114_rule_argument_engines.sql", import.meta.url));
  assert.equal(await digest(released), "c0a64c30afc146cc9ac9d58c6ac2d089deff3434d4f886cbcbcfc2e45015eb8d");
  const transition = await Deno.readTextFile(new URL("../migrations/20261120_transition_engines.sql", import.meta.url));
  assert.equal(await digest(transition), "1626594fd598d77512e214d7802ffb8750add99f5fbf323a680b0e48aa4c79e7");
  const timers = await Deno.readTextFile(new URL("../migrations/20261121_after_timers.sql", import.meta.url));
  assert.equal(await digest(timers), "6a64924add51d531bd28338db09bea3af688f45e2e6031202fffdddc2fad69bd");
  const prior = await Deno.readTextFile(new URL("../migrations/20261126_z_engine_ses.sql", import.meta.url));
  assert.equal(await digest(prior), "427e6a988c857baba753fcb573b5800e9fa4df6538551e397a6bc96e661e95ad");
  const ses2 = await Deno.readTextFile(new URL("../migrations/20261130_ses_engines.sql", import.meta.url));
  assert.equal(await digest(ses2), "8649de0bd10304bb2bc2996ff89b7067acfe66fbc973d9c6800be1ef030043d7");
  const name = "20261209_cached_engines";
  assert.ok(name > "20261208_team_fixture_day_read", "a new carry must append after 20261208_team_fixture_day_read");
  for await (const entry of Deno.readDir(new URL("../services/database/pgroll", import.meta.url))) {
    if (!entry.isFile || !entry.name.endsWith(".json") || entry.name === `${name}.json`) continue;
    assert.ok(`${name}.json` > entry.name, `a new carry must sort after every emitted pgroll migration (${entry.name})`);
  }
  const carry = await Deno.readTextFile(new URL(`../migrations/${name}.sql`, import.meta.url));
  const emitted = JSON.parse(await Deno.readTextFile(new URL(`../services/database/pgroll/${name}.json`, import.meta.url)));
  assert.equal(emitted.operations[0].sql.up, carry, "the carry must be included in the deployment");
  const inputs = JSON.parse(await Deno.readTextFile(new URL("../.pronto/check-inputs.json", import.meta.url)));
  for (const name of ["sofa_provider", "sofa_resource"]) {
    const spec = inputs.reducers[name] as MechaReducerMachine;
    const rules = await Deno.readTextFile(new URL(`../machines/${name}.js`, import.meta.url));
    const { sql } = await compileMechaReducer(spec, rules, { instrument, ses });
    const engine = sql.match(new RegExp(`CREATE OR REPLACE FUNCTION hybrid_${name}\\.engine\\(input jsonb\\) RETURNS jsonb LANGUAGE plv8 AS \\$mecha\\$[\\s\\S]*?\\$mecha\\$;`))?.[0];
    assert.ok(engine, `missing compiled ${name} engine`);
    assert.ok(carry.includes(engine), `the engine carry is stale for ${name}`);
  }
  for (const [name, fuel] of [["sofascore_normalize", 100000], ["sofascore_reconcile", 1000000]] as const) {
    const source = await Deno.readTextFile(new URL(`../rules/sofascore/${name.replace("sofascore_", "")}.js`, import.meta.url));
    const sql = compileFunction({ name, fuel }, source, { instrument, ses });
    const engine = sql.match(/CREATE OR REPLACE FUNCTION pronto_functions\.[\s\S]*?\$function\$;/)?.[0];
    assert.ok(engine, `missing compiled ${name} function`);
    assert.ok(carry.includes(engine), `the function carry is stale for ${name}`);
  }
});
