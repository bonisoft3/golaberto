-- A team's unplayed fixtures by day, with how many come before each day under
-- every category and venue filter the fixture list offers. The reader's own
-- clock and zone choose the day the list opens at; nothing here reads a clock.
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '60s';

DO $$ DECLARE alias record; BEGIN
  IF EXISTS (SELECT 1 FROM pg_class WHERE oid=to_regclass('public.team_fixture_day') AND relkind='r') THEN
    IF EXISTS (SELECT 1 FROM team_fixture_day) THEN
      RAISE EXCEPTION 'read view placeholder team_fixture_day contains rows';
    END IF;
    FOR alias IN SELECT n.nspname,c.relname FROM pg_class c
      JOIN pg_namespace n ON n.oid=c.relnamespace
      JOIN pgroll.migrations m ON n.nspname=m.schema||'_'||m.name
      WHERE m.schema='public' AND c.relname='team_fixture_day' AND c.relkind='v'
    LOOP EXECUTE format('DROP VIEW %I.%I',alias.nspname,alias.relname); END LOOP;
    DROP TABLE team_fixture_day;
  END IF;
END $$;

-- The list's filter is LIKE over side, category and phase, which admits no
-- NULL; a fixture with no day sorts after every dated one and so comes before
-- none.
CREATE OR REPLACE VIEW team_fixture_day WITH (security_invoker=true) AS
SELECT g.team_id::text||':'||c.category||':'||s.side||':'||g.day AS id,
  g.team_id,c.category,s.side,g.day,
  (sum(count(*)) OVER (PARTITION BY g.team_id,c.category,s.side ORDER BY g.day)-count(*))::integer AS games_before,
  count(*)::integer AS games,
  NULL::bigint AS txid,'public:'::text AS scope_id
FROM team_game g
CROSS JOIN LATERAL (VALUES ('*'),(g.category_key)) c(category)
CROSS JOIN LATERAL (VALUES ('*'),(g.side)) s(side)
WHERE g.played IS FALSE AND g.fixture_available IS TRUE AND g.day IS NOT NULL
  AND g.side IS NOT NULL AND g.category_key IS NOT NULL AND g.phase_key IS NOT NULL
GROUP BY g.team_id,c.category,s.side,g.day;
REVOKE ALL ON team_fixture_day FROM PUBLIC,anon,app_user,service,electric;
GRANT SELECT ON team_fixture_day TO anon,app_user,service;
NOTIFY pgrst,'reload schema';
