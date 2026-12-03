import { assertEquals } from "jsr:@std/assert@1";
import { query, replay } from "./db.ts";

Deno.test("historical odds stage as-of strengths, publish only match days and requeue a corrected day", async () => {
	const [home, away, championship, phase, group, first, second, today] = Array
		.from({ length: 8 }, () => crypto.randomUUID());
	const result = await replay(`BEGIN;
    SET LOCAL jit=off;
    DELETE FROM odds_history_dirty;
    INSERT INTO team(id,name,country) VALUES ('${home}','History A','Brasil'), ('${away}','History B','Brasil');
    INSERT INTO championship(id,name,region_name,begins,ends,point_win,point_draw,point_loss)
      VALUES ('${championship}','History season','Brasil','2004-01-01','2004-12-31',3,1,0);
    INSERT INTO phase(id,championship_id,name,sort,bonus_points,bonus_points_threshold)
      VALUES ('${phase}','${championship}','History phase','pt,w,gd,gf,bias,name',0,0);
    INSERT INTO stage_group(id,phase_id,name) VALUES ('${group}','${phase}','History group');
    INSERT INTO team_group(group_id,team_id,bias) VALUES ('${group}','${home}',0),('${group}','${away}',0);
    INSERT INTO team_rating(id,team_id,measure_date,offense,defense,rating)
      VALUES (gen_random_uuid(),'${home}','2004-01-01',1.25,1,50),
        (gen_random_uuid(),'${home}','2004-01-03',2.5,2,50),
        (gen_random_uuid(),'${away}','2004-01-02',0.7,2.5,50);
    INSERT INTO game(id,phase_id,day,kickoff,home_id,away_id,played,home_score,away_score) VALUES
      ('${first}','${phase}','2004-01-01','2004-01-02 01:00Z','${home}','${away}',true,1,0),
      ('${second}','${phase}','2004-01-03','2004-01-03 14:00Z','${home}','${away}',true,3,0);
    -- Shared-rating invalidation also requeues the live seed's published groups.
    DELETE FROM odds_history_dirty WHERE group_id<>'${group}';
    INSERT INTO rating_publication(id,revision) SELECT id,revision FROM rating_request
      ON CONFLICT (id) DO UPDATE SET revision=EXCLUDED.revision;
    DO $$
    DECLARE fixture jsonb; staged integer;
    BEGIN
      SELECT g INTO STRICT fixture FROM jsonb_array_elements(
        odds_history_payload('${group}','2004-01-02')::jsonb->'games'
      ) g WHERE g->>'id'='${second}';
      IF (fixture->>'played')::boolean OR (fixture->>'home_score')::int<>0
          OR (fixture->>'home_off')::numeric<>1.25 OR (fixture->>'away_off')::numeric<>0.7
      THEN RAISE EXCEPTION 'future result or strength leaked into the previous match day: %', fixture; END IF;
      IF odds_history_payload('${group}','2004-01-01') IS NOT NULL THEN
        RAISE EXCEPTION 'a fixture produced odds on its stored day instead of its UTC kickoff day';
      END IF;
      staged:=stage_odds_history();
      IF staged<>1 OR (SELECT day FROM odds_history_input) IS DISTINCT FROM '2004-01-03'::date THEN
        RAISE EXCEPTION 'the newest pending match day was not staged';
      END IF;
    END $$;
    INSERT INTO odds_history_result(id,group_id,team_id,recorded_on,captured_at,position,percent,impossible)
    SELECT i.group_id||':'||m.team_id||':'||i.day||':'||p,i.group_id,m.team_id,i.day,i.captured_at,p,
      CASE WHEN (m.team_id='${home}')=(p=1) THEN 100 ELSE 0 END, m.team_id='${home}' AND p=2
    FROM odds_history_input i JOIN team_group m USING(group_id) CROSS JOIN generate_series(1,2) p;
    SET LOCAL ROLE service;
    SELECT complete_odds_history();
    RESET ROLE;
    DO $$ BEGIN
      IF (SELECT day FROM odds_history_input) IS DISTINCT FROM '2004-01-02'::date THEN
        RAISE EXCEPTION 'the next match day was not staged after publication';
      END IF;
      IF (SELECT array_agg(impossible ORDER BY position) FROM team_odds_history
          WHERE group_id='${group}' AND team_id='${home}' AND recorded_on='2004-01-03')
          IS DISTINCT FROM ARRAY[false,true] OR EXISTS (SELECT FROM team_odds_history
          WHERE group_id='${group}' AND team_id='${away}' AND impossible)
      THEN RAISE EXCEPTION 'publication lost the distinction between proven and unobserved zeroes'; END IF;
    END $$;
    UPDATE team_odds_history SET recorded_on='2004-01-02' WHERE group_id='${group}';
    DO $$ BEGIN
      IF build_team_odds_progress('${group}','${home}')#>>'{snapshots,0,lastGame,homeScore}' IS DISTINCT FROM '1' THEN
        RAISE EXCEPTION 'a backfilled snapshot names a match that took place after its UTC day';
      END IF;
    END $$;
    CREATE TEMP TABLE claimed_result AS
    SELECT i.group_id||':'||m.team_id||':'||i.day||':'||p AS id,i.group_id,m.team_id,
      i.day AS recorded_on,i.captured_at,p AS position,50::double precision AS percent
    FROM odds_history_input i JOIN team_group m USING(group_id) CROSS JOIN generate_series(1,2) p;
    UPDATE game SET home_score=2 WHERE id='${first}';
    DO $$ BEGIN
      IF EXISTS (SELECT 1 FROM odds_history_input) OR
        (SELECT array_agg(day ORDER BY day) FROM odds_history_dirty WHERE group_id='${group}')
          <>ARRAY['2004-01-02'::date,'2004-01-03'::date] THEN
        RAISE EXCEPTION 'a changed score kept a stale capture or left a later day clean';
      END IF;
      IF refresh_odds_history()<>0 THEN
        RAISE EXCEPTION 'the daily drain staged a score change before its ratings published';
      END IF;
    END $$;
    DELETE FROM odds_history_dirty WHERE group_id<>'${group}';
    INSERT INTO odds_history_result SELECT * FROM claimed_result;
    SELECT complete_odds_history();
    DO $$ BEGIN
      IF EXISTS (SELECT FROM odds_history_result) OR EXISTS (SELECT FROM odds_history_input) OR EXISTS (
        SELECT FROM team_odds_history h JOIN claimed_result stale USING (id) WHERE h.captured_at=stale.captured_at
      ) THEN RAISE EXCEPTION 'an old calculation published after the fixture changed'; END IF;
    END $$;
    INSERT INTO rating_publication(id,revision) SELECT id,revision FROM rating_request
      ON CONFLICT (id) DO UPDATE SET revision=EXCLUDED.revision;
    SELECT stage_odds_history();
    DO $$ BEGIN
      IF (SELECT day FROM odds_history_input) IS DISTINCT FROM '2004-01-03'::date
      THEN RAISE EXCEPTION 'the matching rating publication failed to restart the queue'; END IF;
    END $$;
    INSERT INTO game(id,phase_id,day,home_id,away_id,played,home_score,away_score)
      VALUES ('${today}','${phase}',(now() AT TIME ZONE 'UTC')::date,'${home}','${away}',true,7,1);
    INSERT INTO team_rating(id,team_id,measure_date,offense,defense,rating)
      SELECT gen_random_uuid(),id,(now() AT TIME ZONE 'UTC')::date,1,1,50
      FROM team WHERE id IN ('${home}','${away}');
    INSERT INTO rating_publication(id,revision) SELECT id,revision FROM rating_request
      ON CONFLICT (id) DO UPDATE SET revision=EXCLUDED.revision;
    SELECT stage_odds_history();
    INSERT INTO odds_history_result(id,group_id,team_id,recorded_on,captured_at,position,percent)
    SELECT i.group_id||':'||m.team_id||':'||i.day||':'||p,i.group_id,m.team_id,i.day,i.captured_at,p,50
    FROM odds_history_input i JOIN team_group m USING(group_id) CROSS JOIN generate_series(1,2) p;
    SELECT complete_odds_history();
    DO $$ BEGIN
      IF build_team_odds_progress('${group}','${home}')#>>'{snapshots,-1,lastGame,homeScore}' IS DISTINCT FROM '7' THEN
        RAISE EXCEPTION 'the odds tooltip did not include the same-day result with no kickoff';
      END IF;
    END $$;
    SELECT 'ok';
    ROLLBACK;`);
	assertEquals(result.split("\n").at(-1), "ok");
});

Deno.test("publishing computed odds preserves imported history", async () => {
  const [team, championship, phase, group] = Array.from({ length: 4 }, () => crypto.randomUUID());
  const id = `${group}:${team}:2004-01-02:1`;
  const result = await replay(`BEGIN;
    DELETE FROM odds_history_dirty;
    INSERT INTO team(id,name,country) VALUES ('${team}','Imported odds team','Brasil');
    INSERT INTO championship(id,name,region_name,begins,ends) VALUES ('${championship}','Imported odds season','Brasil','2004-01-01','2004-12-31');
    INSERT INTO phase(id,championship_id,name) VALUES ('${phase}','${championship}','Imported odds phase');
    INSERT INTO stage_group(id,phase_id,name) VALUES ('${group}','${phase}','Imported odds group');
    INSERT INTO odds_history_dirty(group_id,day,revision) VALUES ('${group}','2004-01-02',123);
    INSERT INTO odds_history_input(id,group_id,day,revision,captured_at,payload)
      VALUES ('request','${group}','2004-01-02',123,'2004-01-03Z','{}');
    INSERT INTO team_odds_history(id,group_id,team_id,recorded_on,captured_at,position,percent,source) VALUES
      ('${id}','${group}','${team}','2004-01-02','2004-01-03Z',1,12.345,'imported'),
      ('retained:${id}','${group}','${team}','2004-01-02','2004-01-03Z',2,87.655,'imported');
    INSERT INTO odds_history_result(id,group_id,team_id,recorded_on,captured_at,position,percent)
      VALUES ('${id}','${group}','${team}','2004-01-02','2004-01-03Z',1,100);
    SELECT complete_odds_history();
    DO $$ BEGIN
      IF (SELECT count(*) FROM team_odds_history WHERE group_id='${group}' AND source='imported')<>2
        OR (SELECT percent FROM team_odds_history WHERE id='${id}')<>12.345
        OR EXISTS (SELECT FROM team_odds_history WHERE group_id='${group}' AND impossible)
      THEN RAISE EXCEPTION 'computed odds changed imported history'; END IF;
    END $$;
    SELECT 'ok'; ROLLBACK;`);
  assertEquals(result.split("\n").at(-1), "ok");
});

Deno.test("future fixture edits fence in-flight history and requeue earlier match days", async () => {
  const [home, away, championship, phase, group, played, future] = Array.from({ length: 7 }, () => crypto.randomUUID());
  const result = await replay(`BEGIN;
    DO $$ BEGIN
      IF NOT has_table_privilege('service','public.odds_history_input','SELECT')
        OR NOT has_table_privilege('service','public.rating_request','SELECT')
        OR has_table_privilege('anon','public.odds_history_input','SELECT')
        OR has_table_privilege('electric','public.rating_request','SELECT') THEN
        RAISE EXCEPTION 'odds CDC source privileges are inconsistent';
      END IF;
    END $$;
    DELETE FROM odds_history_dirty;
    INSERT INTO team(id,name,country) VALUES ('${home}','History A','Brasil'),('${away}','History B','Brasil');
    INSERT INTO championship(id,name,region_name,begins,ends) VALUES ('${championship}','Season','Brasil','2004-01-01','2004-12-31');
    INSERT INTO phase(id,championship_id,name,sort) VALUES ('${phase}','${championship}','Phase','pt,w,gd,gf,bias,name');
    INSERT INTO stage_group(id,phase_id,name) VALUES ('${group}','${phase}','Group');
    INSERT INTO team_group(group_id,team_id,bias) VALUES ('${group}','${home}',0),('${group}','${away}',0);
    INSERT INTO game(id,phase_id,day,home_id,away_id,played,home_score,away_score) VALUES
      ('${played}','${phase}','2004-01-01','${home}','${away}',true,1,0),
      ('${future}','${phase}','2004-01-10','${home}','${away}',false,NULL,NULL);
    INSERT INTO team_rating(id,team_id,measure_date,offense,defense,rating) VALUES
      (gen_random_uuid(),'${home}','2004-01-01',1,1,50),(gen_random_uuid(),'${away}','2004-01-01',1,1,50);
    DELETE FROM odds_history_dirty WHERE group_id<>'${group}';
    INSERT INTO rating_publication(id,revision) SELECT id,revision FROM rating_request
      ON CONFLICT(id) DO UPDATE SET revision=EXCLUDED.revision;
    SELECT stage_odds_history();
    INSERT INTO team_odds_history(id,group_id,team_id,recorded_on,captured_at,position,percent,source)
      VALUES ('imported:${group}','${group}','${home}','2004-01-01','2004-01-02Z',1,12.5,'imported');
    CREATE TEMP TABLE old_capture AS SELECT * FROM odds_history_input WHERE group_id='${group}';
    CREATE TEMP TABLE old_results AS
      SELECT i.group_id||':'||m.team_id||':'||i.day||':'||p AS id,i.group_id,m.team_id,
        i.day AS recorded_on,i.captured_at,p AS position,50::double precision AS percent
      FROM old_capture i JOIN team_group m USING(group_id) CROSS JOIN generate_series(1,2) p;
    CREATE TEMP TABLE prior_rating_request AS SELECT revision FROM rating_request;
    UPDATE game SET home_field='right' WHERE id='${future}';
    SELECT stage_odds_history();
    DO $$ BEGIN
      IF NOT EXISTS(SELECT FROM odds_history_input i JOIN old_capture old ON old.id=i.id
          WHERE i.revision>old.revision AND i.captured_at>old.captured_at
            AND EXISTS(SELECT FROM jsonb_array_elements(i.payload::jsonb->'games') g
              WHERE g->>'id'='${future}' AND g->>'home_field'='right')) THEN
        RAISE EXCEPTION 'future fixture edit did not replace the staged input';
      END IF;
    END $$;
    INSERT INTO odds_history_result SELECT * FROM old_results;
    SELECT complete_odds_history();
    DO $$ BEGIN
      IF EXISTS(SELECT FROM team_odds_history h JOIN old_results old USING(id) WHERE h.captured_at=old.captured_at)
        OR EXISTS(SELECT FROM odds_history_result)
        OR NOT EXISTS(SELECT FROM odds_history_input WHERE group_id='${group}') THEN
        RAISE EXCEPTION 'stale odds published or displaced the replacement capture';
      END IF;
    END $$;
    CREATE TEMP TABLE before_configuration AS SELECT * FROM odds_history_input WHERE group_id='${group}';
    UPDATE team_group SET bias=1 WHERE group_id='${group}' AND team_id='${home}';
    SELECT stage_odds_history();
    DO $$ BEGIN
      IF NOT EXISTS(SELECT FROM odds_history_input i JOIN before_configuration old ON old.id=i.id
        WHERE i.revision>old.revision AND EXISTS(SELECT FROM jsonb_array_elements(i.payload::jsonb->'members') m
          WHERE m->>'team_id'='${home}' AND (m->>'bias')::numeric=1))
        OR NOT EXISTS(SELECT FROM team_odds_history WHERE id='imported:${group}' AND source='imported' AND percent=12.5)
        OR NOT EXISTS(SELECT FROM rating_request JOIN prior_rating_request USING (revision))
      THEN RAISE EXCEPTION 'configuration change was not fenced or imported history changed'; END IF;
    END $$;
    DELETE FROM stage_group WHERE id='${group}';
    SELECT 'ok'; ROLLBACK;`);
  assertEquals(result.split("\n").at(-1), "ok");
});

Deno.test("a missing historical fit remains pending without blocking ready groups", async () => {
  const [a, b, c, d, championship, phase, blocked, ready] = Array.from({ length: 8 }, () => crypto.randomUUID());
  const result = await replay(`BEGIN;
    SET LOCAL jit=on;
    DELETE FROM odds_history_dirty;
    INSERT INTO team(id,name,country) VALUES ('${a}','Pending A','Brasil'),('${b}','Pending B','Brasil'),('${c}','Ready A','Brasil'),('${d}','Ready B','Brasil');
    INSERT INTO championship(id,name,region_name,begins,ends) VALUES ('${championship}','History isolation','Brasil','2004-01-01',(now() AT TIME ZONE 'UTC')::date);
    INSERT INTO phase(id,championship_id,name) VALUES ('${phase}','${championship}','History isolation phase');
    INSERT INTO stage_group(id,phase_id,name) VALUES ('${blocked}','${phase}','Pending'),('${ready}','${phase}','Ready');
    INSERT INTO team_group(group_id,team_id) VALUES ('${blocked}','${a}'),('${blocked}','${b}'),('${ready}','${c}'),('${ready}','${d}');
    INSERT INTO game(phase_id,day,home_id,away_id,played,home_score,away_score) VALUES
      ('${phase}','2004-01-03','${a}','${b}',true,1,0),
      ('${phase}','2004-01-02','${c}','${d}',true,1,0),
      ('${phase}','2004-01-10','${a}','${b}',false,NULL,NULL),
      ('${phase}','2004-01-10','${c}','${d}',false,NULL,NULL);
    INSERT INTO team_rating(id,team_id,measure_date,offense,defense,rating) VALUES
      (gen_random_uuid(),'${c}','2004-01-02',1,1,50),
      (gen_random_uuid(),'${d}','2004-01-02',1,1,50);
    DELETE FROM odds_history_dirty;
    INSERT INTO odds_history_dirty(group_id,day) VALUES ('${blocked}','2004-01-03'),('${ready}','2004-01-02');
    INSERT INTO rating_publication(id,revision) SELECT id,revision FROM rating_request ON CONFLICT(id) DO UPDATE SET revision=EXCLUDED.revision;
    DO $$ DECLARE staged integer; BEGIN
      staged:=stage_odds_history();
      IF current_setting('jit')<>'on' THEN RAISE EXCEPTION 'staging changed the caller JIT setting'; END IF;
      IF staged<>1 OR (SELECT group_id FROM odds_history_input) IS DISTINCT FROM '${ready}'::uuid
        OR NOT EXISTS (SELECT FROM odds_history_dirty WHERE group_id='${blocked}')
      THEN RAISE EXCEPTION 'a missing fit prevented a ready group from staging'; END IF;
    END $$;
    DELETE FROM odds_history_dirty WHERE group_id='${ready}';
    DO $$ DECLARE staged integer; BEGIN
      staged:=stage_odds_history();
      IF staged<>0 OR EXISTS (SELECT FROM odds_history_input) THEN
        RAISE EXCEPTION 'staged a historical day without its fit';
      END IF;
      staged:=refresh_odds_history();
      IF staged<>1 OR EXISTS (SELECT FROM odds_history_input WHERE group_id='${blocked}')
        OR NOT EXISTS (SELECT FROM odds_history_dirty WHERE group_id='${ready}' AND day='2004-01-02')
        OR NOT EXISTS (SELECT FROM odds_history_dirty WHERE group_id='${blocked}' AND day='2004-01-03')
        OR NOT EXISTS (SELECT FROM rating_publication JOIN rating_request USING(id,revision))
      THEN RAISE EXCEPTION 'a pending fit interrupted rating publication or left its queue'; END IF;
    END $$;
    SELECT 'ok'; ROLLBACK;`);
  assertEquals(result.split("\n").at(-1), "ok");
});


Deno.test("rating corrections and eligibility changes invalidate history in other groups", async () => {
  const [a, b, c, d, championship, youth, category, phase, otherPhase, group, otherGroup, game] = Array.from({ length: 12 }, () => crypto.randomUUID());
  const result = await replay(`BEGIN;
    DELETE FROM odds_history_dirty;
    INSERT INTO team(id,name,country) VALUES ('${a}','Correction A','Brasil'),('${b}','Correction B','Brasil'),('${c}','Correction C','Brasil'),('${d}','Correction D','Brasil');
    INSERT INTO category(id,name) VALUES ('${category}','History youth');
    INSERT INTO championship(id,name,region_name,begins,ends,category_id) VALUES
      ('${championship}','Professional history','Brasil','2004-01-01','2004-12-31',NULL),
      ('${youth}','Youth history','Brasil','2004-01-01','2004-12-31','${category}');
    INSERT INTO phase(id,championship_id,name) VALUES ('${phase}','${championship}','Edited'),('${otherPhase}','${championship}','Other');
    INSERT INTO stage_group(id,phase_id,name) VALUES ('${group}','${phase}','Edited'),('${otherGroup}','${otherPhase}','Other');
    INSERT INTO team_group(group_id,team_id) VALUES ('${group}','${a}'),('${group}','${b}'),('${otherGroup}','${c}'),('${otherGroup}','${d}');
    INSERT INTO game(id,phase_id,day,home_id,away_id,played,home_score,away_score) VALUES
      ('${game}','${phase}','2004-01-02','${a}','${b}',true,1,0),
      (gen_random_uuid(),'${otherPhase}','2003-12-31','${c}','${d}',true,1,0),
      (gen_random_uuid(),'${otherPhase}','2004-01-03','${c}','${d}',true,1,0);
    INSERT INTO team_odds_history(id,group_id,team_id,recorded_on,captured_at,position,percent,source) VALUES
      ('other:${otherGroup}','${otherGroup}','${c}','2004-01-03','2004-01-04Z',1,40,'computed'),
      ('earlier:${otherGroup}','${otherGroup}','${c}','2004-01-01','2004-01-04Z',1,45,'computed'),
      ('imported:${otherGroup}','${otherGroup}','${d}','2004-01-04','2004-01-05Z',1,55,'imported');
    DELETE FROM odds_history_dirty;
    INSERT INTO odds_history_dirty(group_id,day) VALUES ('${otherGroup}','2004-01-03');
    INSERT INTO odds_history_input(id,group_id,day,revision,captured_at,payload)
      SELECT 'other-capture',group_id,day,revision,'2004-01-04Z','{}' FROM odds_history_dirty;
    INSERT INTO odds_history_replayed_day(group_id,day) VALUES ('${otherGroup}','2004-01-03');
    INSERT INTO team_rating(id,team_id,measure_date,offense,defense,rating) VALUES
      (gen_random_uuid(),'${c}','2003-12-31',1,1,50),(gen_random_uuid(),'${d}','2003-12-31',1,1,50);
    INSERT INTO rating_publication(id,revision) SELECT id,revision FROM rating_request
      ON CONFLICT(id) DO UPDATE SET revision=EXCLUDED.revision;
    DELETE FROM odds_history_rating_revision;
    CREATE TEMP TABLE previous_revision AS SELECT revision FROM rating_request;
    UPDATE game SET home_score=2 WHERE id='${game}';
    INSERT INTO odds_history_result(id,group_id,team_id,recorded_on,captured_at,position,percent)
      VALUES ('other:${otherGroup}','${otherGroup}','${c}','2004-01-03','2004-01-04Z',1,99);
    SELECT complete_odds_history();
    DO $$ BEGIN
      IF NOT EXISTS (SELECT FROM odds_history_dirty WHERE group_id='${otherGroup}' AND day='2004-01-03')
        OR EXISTS (SELECT FROM odds_history_dirty WHERE group_id='${otherGroup}' AND day='2004-01-01')
        OR EXISTS (SELECT FROM odds_history_input)
        OR EXISTS (SELECT FROM odds_history_result)
        OR (SELECT percent FROM team_odds_history WHERE id='other:${otherGroup}')<>40
        OR EXISTS (SELECT FROM rating_request JOIN previous_revision USING(revision))
      THEN RAISE EXCEPTION 'a corrected result left another group on stale ratings'; END IF;
    END $$;
    INSERT INTO odds_history_dirty(group_id,day) VALUES ('${otherGroup}','2003-12-31');
    SELECT stage_odds_history();
    DO $$ BEGIN
      IF (SELECT day FROM odds_history_input) IS DISTINCT FROM '2003-12-31'::date
        OR NOT EXISTS (SELECT FROM odds_history_dirty WHERE group_id='${otherGroup}' AND day='2004-01-03')
      THEN RAISE EXCEPTION 'a pending rating fit blocked work before the correction'; END IF;
    END $$;
    DELETE FROM odds_history_dirty;
    UPDATE previous_revision SET revision=(SELECT revision FROM rating_request);
    UPDATE phase SET championship_id='${youth}' WHERE id='${phase}';
    DO $$ BEGIN
      IF EXISTS (SELECT FROM rating_request JOIN previous_revision USING(revision))
        OR (SELECT count(*) FROM odds_history_dirty WHERE group_id='${otherGroup}')<>1
        OR (SELECT percent FROM team_odds_history WHERE id='earlier:${otherGroup}') IS DISTINCT FROM 45::double precision
      THEN RAISE EXCEPTION 'moving a phase out of the professional archive left stale history'; END IF;
    END $$;
    DELETE FROM odds_history_dirty;
    UPDATE previous_revision SET revision=(SELECT revision FROM rating_request);
    UPDATE championship SET category_id=NULL WHERE id='${youth}';
    DO $$ BEGIN
      IF EXISTS (SELECT FROM rating_request JOIN previous_revision USING(revision))
        OR (SELECT count(*) FROM odds_history_dirty WHERE group_id='${otherGroup}')<>1
        OR (SELECT percent FROM team_odds_history WHERE id='earlier:${otherGroup}') IS DISTINCT FROM 45::double precision
        OR (SELECT percent FROM team_odds_history WHERE id='imported:${otherGroup}')<>55
      THEN RAISE EXCEPTION 'changing professional eligibility left stale or altered imported history'; END IF;
    END $$;
    DELETE FROM odds_history_dirty;
    INSERT INTO odds_history_dirty(group_id,day) VALUES ('${otherGroup}','2004-01-01');
    INSERT INTO rating_publication(id,revision) SELECT id,revision FROM rating_request
      ON CONFLICT(id) DO UPDATE SET revision=EXCLUDED.revision;
    SELECT stage_odds_history();
    DO $$ BEGIN
      IF EXISTS (SELECT FROM odds_history_dirty WHERE group_id='${otherGroup}')
        OR (SELECT percent FROM team_odds_history WHERE id='earlier:${otherGroup}') IS DISTINCT FROM 45::double precision
      THEN RAISE EXCEPTION 'replay removed the old off-day snapshot'; END IF;
    END $$;
    INSERT INTO odds_history_dirty(group_id,day) VALUES ('${otherGroup}','2003-12-31');
    UPDATE game SET day='2099-01-03' WHERE id='${game}';
    DO $$ BEGIN
      IF NOT EXISTS (SELECT FROM odds_history_rating_revision WHERE first_day='-infinity'::date)
        OR stage_odds_history()<>0
        OR EXISTS (SELECT FROM odds_history_input)
      THEN RAISE EXCEPTION 'moving the archive anchor did not block earlier fits'; END IF;
    END $$;
    DELETE FROM odds_history_rating_revision;
    DELETE FROM game WHERE id='${game}';
    DO $$ BEGIN
      IF NOT EXISTS (SELECT FROM odds_history_rating_revision WHERE first_day='-infinity'::date)
        OR stage_odds_history()<>0
      THEN RAISE EXCEPTION 'removing the last result of the latest month did not block earlier fits'; END IF;
    END $$;
    SELECT 'ok'; ROLLBACK;`);
  assertEquals(result.split("\n").at(-1), "ok");
});

Deno.test("odds publication waits for the projection turn before taking its queue lock", async () => {
  const { default: postgres } = await import("npm:postgres@3.4.9");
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

Deno.test("zone odds distinguish a proven clinch from a small or unresolved tail", async () => {
  const result = await query(`SELECT
    odds_zone_percent('{"1":93.7078901036586,"2":6.292109896338362,"3":0}', ARRAY[1,2], ARRAY[3]) = 100
    AND odds_zone_percent('{"1":93.59328692673795,"2":6.348992754117785,"3":0.05772031917067996,"4":0}', ARRAY[1,2,3], ARRAY[4]) = 100
    AND odds_zone_percent('{"1":99.999999999997,"2":0}', ARRAY[1], '{}'::integer[]) = 99.999999999997
    AND odds_zone_percent('{"1":100,"2":1e-40}', ARRAY[1], '{}'::integer[]) = 100 - 1e-40::numeric
    AND odds_zone_percent('{"1":100,"2":1e-40}', ARRAY[2], '{}'::integer[]) = 1e-40
    AND odds_zone_percent('{"1":30,"2":0,"3":69.999999999998}', ARRAY[1,3], ARRAY[2]) = 100`);
  assertEquals(result, "t");
});

Deno.test("zone series agree with progress on complete days and preserve partial historical points", async () => {
  const [a, b, c, championship, phase, group, top, sparse] = Array.from({ length: 8 }, () => crypto.randomUUID());
  const result = await query(`BEGIN;
    INSERT INTO team(id,name,country) VALUES ('${a}','Series A','Brasil'),('${b}','Series B','Brasil'),('${c}','Series C','Brasil');
    INSERT INTO championship(id,name,region_name,begins,ends,point_win,point_draw,point_loss)
      VALUES ('${championship}','Zone series','Brasil','2004-01-01','2004-12-31',3,1,0);
    INSERT INTO phase(id,championship_id,name,sort,bonus_points,bonus_points_threshold)
      VALUES ('${phase}','${championship}','Series phase','pt,w,gd,gf',0,0);
    INSERT INTO stage_group(id,phase_id,name) VALUES ('${group}','${phase}','Series group');
    INSERT INTO team_group(group_id,team_id,bias) VALUES ('${group}','${a}',0),('${group}','${b}',0),('${group}','${c}',0);
    INSERT INTO zone(id,group_id,name,color,first,last,positions) VALUES
      ('${top}','${group}','Top two','qualify',1,2,''),('${sparse}','${group}','First and third','qualify',1,3,'1,3');
    INSERT INTO game(id,phase_id,day,home_id,away_id,played,home_score,away_score)
      SELECT gen_random_uuid(),'${phase}','2004-01-01'::date+d,'${a}','${b}',true,1,0 FROM generate_series(0,3) d;
    INSERT INTO team_odds_history(id,group_id,team_id,recorded_on,position,percent,source,impossible)
      SELECT '${group}:${a}:'||('2004-01-01'::date+d)::text||':'||p,'${group}','${a}','2004-01-01'::date+d,p,pct,'computed',proof
      FROM (VALUES (0,1,93.7078901036586,false),(0,2,6.292109896338362,false),(0,3,0,true),
        (1,1,94,false),(1,2,1e-40,false),(1,3,6,false),
        (2,1,93.7078901036586,false),(2,2,6.292109896338362,false),(3,1,94,false)) h(d,p,pct,proof);
    WITH projections AS (
      SELECT build_team_odds_series('${group}','${a}',1,2)#>'{series,0,points}' AS top,
        build_team_odds_series('${group}','${a}',1,3,'1,3')#>'{series,0,points}' AS sparse,
        build_team_odds_progress('${group}','${a}')->'snapshots' AS snapshots
    )
    SELECT jsonb_array_length(snapshots)=2 AND jsonb_array_length(top)=3 AND jsonb_array_length(sparse)=2
      AND top#>'{0,y}'='100'::jsonb AND top#>'{0,y}'=snapshots#>'{0,zoneValues,${top}}'
      AND sparse#>'{1,y}'=to_jsonb(100-1e-40::numeric) AND sparse#>'{1,y}'=snapshots#>'{1,zoneValues,${sparse}}'
      AND top#>>'{2,label}'='2004-01-03' AND top#>'{2,y}'=
        to_jsonb(93.7078901036586::double precision+6.292109896338362::double precision)
    FROM projections;
    ROLLBACK;`);
  assertEquals(result, "t");
});
