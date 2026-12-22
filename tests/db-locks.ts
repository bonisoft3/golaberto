// Lock-ordering checks across concurrent PostgreSQL connections in the cluster.
import { assertEquals } from "jsr:@std/assert@1";
import postgres from "npm:postgres@3.4.9";
import { query } from "./db.ts";

const id = () => crypto.randomUUID();

Deno.test("Sofa tick waits for admission's budget lock before touching sources", async () => {
  const connect = () => postgres(Deno.env.get("DATABASE_URL")!, { max: 1, fetch_types: false });
  const holder = connect(), ticker = connect();
  let holding = false;
  let pending: Promise<unknown> | undefined;
  try {
    const [{ pid }] = await ticker`SELECT pg_backend_pid() AS pid`;
    const [{ pid: holderPid }] = await holder`SELECT pg_backend_pid() AS pid`;
    await holder`BEGIN`;
    holding = true;
    await holder`SELECT 1 FROM sofa.control WHERE id FOR UPDATE`;
    await ticker`BEGIN`;
    pending = ticker`SELECT sofa.tick()`.execute();
    const settled = Promise.allSettled([pending]);
    const deadline = Date.now() + 10_000;
    while (await query(`SELECT ${holderPid}=ANY(pg_blocking_pids(${pid}))`) !== "t") {
      if (Date.now() >= deadline) throw new Error("Sofa tick did not wait for the budget lock");
      await new Promise((resolve) => setTimeout(resolve, 50));
    }
    assertEquals(await query(`SELECT count(*) FROM pg_locks l JOIN pg_class c ON c.oid=l.relation
      JOIN pg_namespace n ON n.oid=c.relnamespace WHERE l.pid=${pid} AND n.nspname='sofa' AND c.relname='source'
      AND l.mode='RowExclusiveLock'`), "0");
    await holder`COMMIT`;
    holding = false;
    const [result] = await settled;
    if (result.status === "rejected") throw result.reason;
    await ticker`ROLLBACK`;
  } finally {
    if (holding) await holder`ROLLBACK`;
    if (pending) await Promise.allSettled([pending]);
    await Promise.all([holder.end(), ticker.end()]);
  }
});

Deno.test("Sofa tick skips a settling stale request and reviews it on the next tick", async () => {
  const database = `sofa_lock_${id().replaceAll("-", "")}`;
  const url = new URL(Deno.env.get("DATABASE_URL")!);
  const admin = postgres(url.toString(), { max: 1, fetch_types: false });
  let holder: ReturnType<typeof postgres> | undefined;
  let ticker: ReturnType<typeof postgres> | undefined;
  await admin.unsafe(`CREATE DATABASE "${database}"`);
  try {
    url.pathname = `/${database}`;
    holder = postgres(url.toString(), { max: 1, fetch_types: false });
    ticker = postgres(url.toString(), { max: 1, fetch_types: false });
    await ticker.unsafe(`
      CREATE SCHEMA sofa;
      CREATE TABLE sofa.control(id boolean PRIMARY KEY);
      INSERT INTO sofa.control VALUES(true);
      CREATE TABLE sofa.source(id uuid,championship_id uuid,enabled boolean);
      CREATE TABLE public.championship(id uuid,ends date);
      CREATE TABLE public.sofa_tick(tick_at timestamptz);
      CREATE TABLE public.sofa_request(id uuid PRIMARY KEY,status text,stuck_at timestamptz,admitted_at timestamptz,source_id uuid,resource_key text);
      CREATE TABLE sofa.event(source_id uuid,snapshot jsonb);
      CREATE TABLE public.phase(id uuid,championship_id uuid);
      CREATE TABLE public.game(phase_id uuid,played boolean,sync_status text);
      CREATE TABLE sofa.reviews(id uuid);
      CREATE FUNCTION sofa.review_item(uuid,text,text,text,jsonb) RETURNS void LANGUAGE sql AS $$ INSERT INTO sofa.reviews VALUES (($5->>'request')::uuid) $$;
      CREATE FUNCTION sofa.seed_fixtures(timestamptz) RETURNS void LANGUAGE sql AS $$ SELECT $$;
      CREATE FUNCTION sofa.admit() RETURNS integer LANGUAGE plpgsql AS $$ BEGIN PERFORM 1 FROM sofa.control WHERE id FOR UPDATE; RETURN 0; END $$;
      INSERT INTO public.sofa_request VALUES ('00000000-0000-0000-0000-000000000001','acquiring',NULL,now()-interval '1 hour',NULL,'test');
    `);
    await ticker.unsafe(await Deno.readTextFile(new URL("../services/database/sql/060_sofascore_lock_order.sql", import.meta.url)));
    await holder`BEGIN`;
    await holder`SELECT id FROM sofa_request FOR UPDATE`;
    await ticker`SET statement_timeout='2s'`;
    await ticker`SELECT sofa.tick()`;
    assertEquals((await ticker`SELECT stuck_at IS NULL AS pending FROM sofa_request`)[0].pending, true);
    assertEquals((await ticker`SELECT count(*)::integer AS n FROM sofa.reviews`)[0].n, 0);
    await holder`SELECT 1 FROM sofa.control WHERE id FOR UPDATE`;
    await holder`ROLLBACK`;
    await ticker`SELECT sofa.tick()`;
    assertEquals((await ticker`SELECT stuck_at IS NOT NULL AS flagged FROM sofa_request`)[0].flagged, true);
    assertEquals((await ticker`SELECT count(*)::integer AS n FROM sofa.reviews`)[0].n, 1);
    await ticker`SELECT sofa.tick()`;
    assertEquals((await ticker`SELECT count(*)::integer AS n FROM sofa.reviews`)[0].n, 1);
  } finally {
    if (holder) await holder.end();
    if (ticker) await ticker.end();
    await admin.unsafe(`DROP DATABASE "${database}"`);
    await admin.end();
  }
});

Deno.test("odds publication waits for the projection turn before taking its queue lock", async () => {
  const url = Deno.env.get("DATABASE_URL");
  if (url === undefined) throw new Error("DATABASE_URL is unset");
  const options = {
    max: 1,
    fetch_types: false,
    connection: { "pgroll.no_inferred_migrations": "TRUE" },
  };
  const projection = postgres(url, options);
  const publication = postgres(url, options);
  let pending: Promise<{ error: unknown | null }> | undefined;
  let settled = false;
  try {
    await projection`BEGIN`;
    await projection`SELECT take_team_projection_turn()`;
    const [{ pid: projectionPid }] = await projection`SELECT pg_backend_pid() AS pid`;
    await publication`BEGIN`;
    await publication`SET LOCAL statement_timeout = '15s'`;
    const [{ pid: publicationPid }] = await publication`SELECT pg_backend_pid() AS pid`;
    pending = publication`SELECT complete_odds_history()`.then(
      () => {
        settled = true;
        return { error: null };
      },
      (error: unknown) => {
        settled = true;
        return { error };
      },
    );
    const deadline = performance.now() + 10000;
    for (;;) {
      const [{ blocked, waiting, owns_queue }] = await projection`
        SELECT ${projectionPid}::integer = ANY(pg_blocking_pids(${publicationPid}::integer)) AS blocked,
          EXISTS (SELECT FROM pg_locks WHERE pid=${publicationPid}::integer AND locktype='advisory'
            AND classid=715030 AND objid=1 AND objsubid=2 AND NOT granted) AS waiting,
          EXISTS (SELECT FROM pg_locks WHERE pid=${publicationPid}::integer AND locktype='advisory'
            AND classid=721630 AND objid=16 AND objsubid=2 AND granted) AS owns_queue`;
      assertEquals(owns_queue, false, "publication took the odds lock before the projection turn");
      if (blocked && waiting) break;
      if (settled) throw new Error("publication did not wait for the held projection turn");
      if (performance.now() >= deadline) throw new Error("publication did not reach the projection lock within 10s");
      await new Promise((resolve) => setTimeout(resolve, 10));
    }
    const [{ acquired }] = await projection`SELECT pg_try_advisory_xact_lock(721630,16) AS acquired`;
    assertEquals(acquired, true, "a projection writer cannot enter the odds queue while publication waits");
  } finally {
    try {
      await projection`ROLLBACK`;
      if (pending) {
        const result = await pending;
        if (result.error !== null) throw result.error;
      }
    } finally {
      try {
        await publication`ROLLBACK`;
      } finally {
        await Promise.all([projection.end(), publication.end()]);
      }
    }
  }
});
