BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '60s';

REVOKE ALL ON public.rating_request,public.rating_publication,public.odds_history_result FROM PUBLIC,anon,app_user,electric;
GRANT SELECT,INSERT,UPDATE,DELETE ON public.rating_publication,public.odds_history_result TO service;

CREATE SEQUENCE IF NOT EXISTS public.odds_history_revision;
INSERT INTO public.rating_request(id,revision) VALUES ('a1c16bb4-1f4d-4f22-9a92-6c2fc8b17254','0')
ON CONFLICT (id) DO NOTHING;
CREATE TABLE IF NOT EXISTS public.odds_history_dirty (
  group_id uuid NOT NULL REFERENCES public.stage_group(id) ON DELETE CASCADE,
  day date NOT NULL,
  revision bigint NOT NULL DEFAULT nextval('public.odds_history_revision'),
  PRIMARY KEY (group_id,day)
);
CREATE TABLE IF NOT EXISTS public.odds_history_rating_revision (
  revision bigint NOT NULL,
  first_day date PRIMARY KEY
);
CREATE TABLE IF NOT EXISTS public.odds_history_replayed_day (
  group_id uuid NOT NULL REFERENCES public.stage_group(id) ON DELETE CASCADE,
  day date NOT NULL,
  PRIMARY KEY (group_id,day)
);
CREATE TABLE IF NOT EXISTS public.odds_history_input (
  id text PRIMARY KEY,
  group_id uuid NOT NULL,
  day date NOT NULL,
  revision bigint NOT NULL,
  captured_at timestamptz NOT NULL,
  payload text NOT NULL
);
DO $$ BEGIN
  IF NOT EXISTS (SELECT FROM pg_constraint WHERE conrelid='public.odds_history_input'::regclass AND conname='odds_history_input_dirty_fk') THEN
    ALTER TABLE public.odds_history_input ADD CONSTRAINT odds_history_input_dirty_fk FOREIGN KEY (group_id,day)
      REFERENCES public.odds_history_dirty(group_id,day) ON DELETE CASCADE;
  END IF;
  IF NOT EXISTS (SELECT FROM pg_constraint WHERE conrelid='public.odds_history_input'::regclass AND conname='odds_history_input_payload_limit') THEN
    ALTER TABLE public.odds_history_input ADD CONSTRAINT odds_history_input_payload_limit CHECK (octet_length(payload)<=1048576);
  END IF;
END $$;
REVOKE ALL ON public.odds_history_dirty,public.odds_history_input,
  public.odds_history_rating_revision,public.odds_history_replayed_day FROM PUBLIC,anon,app_user,electric;

CREATE OR REPLACE FUNCTION public.odds_history_day(kickoff timestamptz, day date) RETURNS date
LANGUAGE sql IMMUTABLE RETURN coalesce((kickoff AT TIME ZONE 'UTC')::date,day);

CREATE OR REPLACE FUNCTION public.odds_history_games(target uuid) RETURNS SETOF public.game
LANGUAGE sql STABLE SET search_path=public,pg_temp AS $$
  SELECT x.* FROM stage_group sg JOIN game x ON x.phase_id=sg.phase_id
  WHERE sg.id=target AND EXISTS (
    SELECT FROM team_group member WHERE member.group_id=target AND member.team_id IN (x.home_id,x.away_id)
  ) AND (x.played OR coalesce(x.sync_status,'scheduled') NOT IN ('cancelled','abandoned','awarded'));
$$;

CREATE OR REPLACE FUNCTION public.invalidate_odds_history_ratings(first_day date) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE requested bigint;
BEGIN
  IF first_day IS NULL THEN RETURN; END IF;
  PERFORM take_team_projection_turn();
  PERFORM pg_advisory_xact_lock(721630,16);
  requested := nextval('odds_history_revision');
  UPDATE rating_request SET revision=requested::text;
  INSERT INTO odds_history_rating_revision(revision,first_day) VALUES (requested,first_day)
  ON CONFLICT ON CONSTRAINT odds_history_rating_revision_pkey DO UPDATE SET revision=EXCLUDED.revision;
  DELETE FROM odds_history_input WHERE day>=first_day;
  INSERT INTO odds_history_dirty(group_id,day)
  SELECT group_id,day FROM odds_history_replayed_day
  WHERE day>=first_day AND day<=(now() AT TIME ZONE 'UTC')::date ORDER BY group_id,day
  ON CONFLICT(group_id,day) DO UPDATE SET revision=EXCLUDED.revision;
END $$;
REVOKE ALL ON FUNCTION public.invalidate_odds_history_ratings(date) FROM PUBLIC,anon,app_user;

CREATE OR REPLACE FUNCTION public.flag_odds_history() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE before_game game; after_game game; rating_day date; old_month date; new_month date;
  today date := (now() AT TIME ZONE 'UTC')::date;
BEGIN
  IF TG_OP <> 'INSERT' THEN before_game:=OLD; END IF;
  IF TG_OP <> 'DELETE' THEN after_game:=NEW; END IF;
  IF TG_OP='UPDATE' AND
    (OLD.phase_id,OLD.home_id,OLD.away_id,OLD.day,OLD.kickoff,OLD.played,OLD.home_score,OLD.away_score,OLD.home_aet,OLD.away_aet,OLD.home_field,OLD.sync_status)
    IS NOT DISTINCT FROM
    (NEW.phase_id,NEW.home_id,NEW.away_id,NEW.day,NEW.kickoff,NEW.played,NEW.home_score,NEW.away_score,NEW.home_aet,NEW.away_aet,NEW.home_field,NEW.sync_status)
  THEN RETURN NULL; END IF;
  IF NOT coalesce(before_game.played,false) AND NOT coalesce(after_game.played,false) THEN RETURN NULL; END IF;

  PERFORM take_team_projection_turn();
  PERFORM pg_advisory_xact_lock(721630,16);
  IF (before_game.phase_id,before_game.home_id,before_game.away_id,before_game.day,before_game.kickoff,
      before_game.played,before_game.home_score,before_game.away_score,before_game.home_aet,before_game.away_aet,before_game.home_field)
    IS DISTINCT FROM
     (after_game.phase_id,after_game.home_id,after_game.away_id,after_game.day,after_game.kickoff,
      after_game.played,after_game.home_score,after_game.away_score,after_game.home_aet,after_game.away_aet,after_game.home_field) THEN
    SELECT min(odds_history_day(f.kickoff,f.day)),
      min(date_trunc('month',odds_history_day(f.kickoff,f.day))::date) FILTER (WHERE f.previous),
      min(date_trunc('month',odds_history_day(f.kickoff,f.day))::date) FILTER (WHERE NOT f.previous)
    INTO rating_day,old_month,new_month
    FROM (VALUES (before_game.phase_id,before_game.kickoff,before_game.day,before_game.played,true),
                 (after_game.phase_id,after_game.kickoff,after_game.day,after_game.played,false))
         AS f(phase_id,kickoff,day,played,previous)
    JOIN phase p ON p.id=f.phase_id JOIN championship c ON c.id=p.championship_id
    WHERE f.played AND c.category_id IS NULL;
    -- A new last played month shifts the rating input window for older fits too.
    IF old_month IS DISTINCT FROM new_month AND NOT EXISTS (
      SELECT FROM game g JOIN phase p ON p.id=g.phase_id JOIN championship c ON c.id=p.championship_id
      WHERE g.id IS DISTINCT FROM coalesce(after_game.id,before_game.id) AND g.played AND c.category_id IS NULL
        AND odds_history_day(g.kickoff,g.day)>=greatest(old_month,new_month)
    ) THEN
      rating_day:='-infinity'::date;
    END IF;
    PERFORM invalidate_odds_history_ratings(rating_day);
  END IF;

  WITH affected AS (
    SELECT DISTINCT sg.id AS group_id,odds_history_day(x.kickoff,x.day) AS first_day
    FROM game AS x
    JOIN stage_group sg ON sg.phase_id=x.phase_id
    JOIN team_group member ON member.group_id=sg.id AND member.team_id IN (x.home_id,x.away_id)
    WHERE x.id IN (before_game.id,after_game.id)
    UNION
    SELECT sg.id,odds_history_day(before_game.kickoff,before_game.day)
    FROM stage_group sg JOIN team_group member ON member.group_id=sg.id
    WHERE sg.phase_id=before_game.phase_id AND member.team_id IN (before_game.home_id,before_game.away_id)
  ), keys AS (
    SELECT group_id,first_day AS day FROM affected WHERE first_day<=today
    UNION
    SELECT a.group_id,odds_history_day(g.kickoff,g.day)
    FROM affected a CROSS JOIN LATERAL odds_history_games(a.group_id) g
    WHERE g.played AND odds_history_day(g.kickoff,g.day) BETWEEN a.first_day AND today
  ), invalidated AS (
    DELETE FROM odds_history_input i USING keys k
    WHERE (i.group_id,i.day)=(k.group_id,k.day)
  )
  INSERT INTO odds_history_dirty(group_id,day)
  SELECT group_id,day FROM keys ORDER BY group_id,day
  ON CONFLICT(group_id,day) DO UPDATE SET revision=EXCLUDED.revision;
  RETURN NULL;
END $$;

DROP TRIGGER IF EXISTS game_odds_history ON public.game;
CREATE TRIGGER game_odds_history AFTER INSERT OR UPDATE OR DELETE ON public.game
FOR EACH ROW EXECUTE FUNCTION public.flag_odds_history();

CREATE OR REPLACE FUNCTION public.odds_history_strength(target uuid, through_day date)
RETURNS TABLE(offense double precision,defense double precision)
LANGUAGE plpgsql STABLE SET search_path=public,pg_temp AS $$
BEGIN
  RETURN QUERY SELECT r.offense::double precision,r.defense::double precision FROM team_rating r
  WHERE r.team_id=target AND r.measure_date BETWEEN through_day-1460 AND through_day
  ORDER BY r.measure_date DESC,r.id LIMIT 1;
  IF FOUND THEN RETURN; END IF;
  IF EXISTS (
    SELECT FROM game g JOIN phase p ON p.id=g.phase_id JOIN championship c ON c.id=p.championship_id
    WHERE g.played AND c.category_id IS NULL AND (g.home_id=target OR g.away_id=target)
      AND odds_history_day(g.kickoff,g.day) BETWEEN through_day-1460 AND through_day
  ) THEN RAISE EXCEPTION USING ERRCODE='PZ001', MESSAGE=format('missing historical rating for team %s on %s with recent results',target,through_day); END IF;
  RETURN QUERY SELECT 0.668::double precision,2.670::double precision;
END $$;

CREATE OR REPLACE FUNCTION public.odds_history_payload(target uuid, through_day date) RETURNS text
LANGUAGE sql STABLE SET search_path=public,pg_temp AS $$
  WITH fixtures AS MATERIALIZED (
    SELECT g.*,odds_history_day(g.kickoff,g.day) AS match_day FROM odds_history_games(target) g
  ), clubs AS (
    SELECT home_id AS team_id FROM fixtures WHERE NOT played OR match_day>through_day
    UNION
    SELECT away_id FROM fixtures WHERE NOT played OR match_day>through_day
  ), strengths AS MATERIALIZED (
    SELECT club.team_id,r.offense,r.defense
    FROM clubs club CROSS JOIN LATERAL odds_history_strength(club.team_id,through_day) r
  ), matches AS (
    SELECT f.id,f.home_id,f.away_id,f.home_field,f.played AND f.match_day<=through_day AS played,
      CASE WHEN f.played AND f.match_day<=through_day THEN f.home_score ELSE 0 END AS home_score,
      CASE WHEN f.played AND f.match_day<=through_day THEN f.away_score ELSE 0 END AS away_score,
      h.offense AS home_off,h.defense AS home_def,a.offense AS away_off,a.defense AS away_def,
      target AS group_id,f.match_day,f.kickoff
    FROM fixtures f LEFT JOIN strengths h ON h.team_id=f.home_id LEFT JOIN strengths a ON a.team_id=f.away_id
  )
  SELECT jsonb_build_object(
    'groups',jsonb_build_array(jsonb_build_object('id',sg.id,'live',true,'sort',p.sort,
      'bonus_points',p.bonus_points,'bonus_points_threshold',p.bonus_points_threshold,
      'win',c.point_win,'draw',c.point_draw,'loss',c.point_loss)),
    'members',(SELECT jsonb_agg(jsonb_build_object('group_id',m.group_id,'team_id',m.team_id,
      'add_sub',m.add_sub,'bias',m.bias) ORDER BY m.team_id) FROM team_group m WHERE m.group_id=target),
    'games',(SELECT jsonb_agg(to_jsonb(m)-'match_day'-'kickoff' ORDER BY m.match_day,m.kickoff,m.id) FROM matches m),
    'zones',coalesce((SELECT jsonb_agg(jsonb_build_object('id',z.id,'group_id',z.group_id,
      'first',z.first,'last',z.last,'positions',z.positions) ORDER BY z.first,z.last,z.id)
      FROM zone z WHERE z.group_id=target),'[]'::jsonb)
  )::text
  FROM stage_group sg JOIN phase p ON p.id=sg.phase_id JOIN championship c ON c.id=p.championship_id
  WHERE sg.id=target AND EXISTS (SELECT FROM fixtures WHERE played AND match_day=through_day)
    AND (SELECT count(*) FROM team_group WHERE group_id=target)>1;
$$;

-- Per-day JIT compilation holds the shared projection lock across an otherwise short scan.
CREATE OR REPLACE FUNCTION public.stage_odds_history() RETURNS integer
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp SET jit=off AS $$
DECLARE request odds_history_dirty; data text; published bigint; pending_day date; today date := (now() AT TIME ZONE 'UTC')::date;
BEGIN
  PERFORM take_team_projection_turn();
  PERFORM pg_advisory_xact_lock(721630,16);
  IF EXISTS (SELECT FROM odds_history_input) THEN RETURN 0; END IF;
  SELECT publication.revision::bigint INTO published
  FROM rating_publication publication JOIN rating_request USING (id);
  IF published IS NULL THEN RETURN 0; END IF;
  DELETE FROM odds_history_rating_revision WHERE revision<=published;
  SELECT min(first_day) INTO pending_day FROM odds_history_rating_revision;

  FOR request IN SELECT * FROM odds_history_dirty
    WHERE pending_day IS NULL OR day<pending_day
    ORDER BY (day=today) DESC,day DESC,group_id FOR UPDATE LOOP
    -- Keep complete snapshots captured before the replay pipeline owned these dates.
    IF NOT EXISTS (SELECT FROM odds_history_replayed_day WHERE group_id=request.group_id AND day=request.day)
      AND EXISTS (SELECT FROM team_odds_history
        WHERE group_id=request.group_id AND recorded_on=request.day AND source='computed') THEN
      DELETE FROM odds_history_dirty WHERE (group_id,day,revision)=(request.group_id,request.day,request.revision);
      CONTINUE;
    END IF;
    BEGIN
      data:=odds_history_payload(request.group_id,request.day);
    EXCEPTION WHEN SQLSTATE 'PZ001' THEN
      CONTINUE;
    END;
    IF data IS NOT NULL THEN
      INSERT INTO odds_history_input(id,group_id,day,revision,captured_at,payload) VALUES (request.group_id::text||':'||request.day,request.group_id,
        request.day,request.revision,clock_timestamp(),data);
      RETURN 1;
    END IF;
    DELETE FROM team_odds_history WHERE group_id=request.group_id AND recorded_on=request.day AND source='computed';
    DELETE FROM odds_history_replayed_day WHERE group_id=request.group_id AND day=request.day;
    DELETE FROM odds_history_dirty WHERE (group_id,day,revision)=(request.group_id,request.day,request.revision);
  END LOOP;
  RETURN 0;
END $$;

CREATE OR REPLACE FUNCTION public.complete_odds_history() RETURNS integer
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE completed integer;
BEGIN
  PERFORM take_team_projection_turn();
  PERFORM pg_advisory_xact_lock(721630,16);
  DELETE FROM odds_history_result r WHERE NOT EXISTS (
    SELECT FROM odds_history_input i
    WHERE (i.group_id,i.day,i.captured_at)=(r.group_id,r.recorded_on,r.captured_at));
  IF NOT EXISTS (SELECT FROM odds_history_result) THEN RETURN 0; END IF;

  DELETE FROM team_odds_history h USING odds_history_input i
  WHERE (h.group_id,h.recorded_on)=(i.group_id,i.day)
    AND h.source='computed' AND NOT EXISTS (SELECT FROM odds_history_result r WHERE r.id=h.id);
  INSERT INTO team_odds_history AS history(id,group_id,team_id,recorded_on,captured_at,position,percent,source)
  SELECT id,group_id,team_id,recorded_on,captured_at,position,percent,'computed' FROM odds_history_result
  ON CONFLICT (id) DO UPDATE SET captured_at=EXCLUDED.captured_at,percent=EXCLUDED.percent,source=EXCLUDED.source
  WHERE history.source='computed';
  INSERT INTO odds_history_replayed_day(group_id,day)
  SELECT DISTINCT group_id,recorded_on FROM odds_history_result ON CONFLICT DO NOTHING;
  DELETE FROM odds_history_result;
  DELETE FROM odds_history_dirty d USING odds_history_input i
  WHERE (d.group_id,d.day,d.revision)=(i.group_id,i.day,i.revision);
  GET DIAGNOSTICS completed=ROW_COUNT;
  IF completed=0 THEN RETURN 0; END IF;
  RETURN stage_odds_history();
END $$;

CREATE OR REPLACE FUNCTION public.queue_missing_odds_history() RETURNS integer
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE today date := (now() AT TIME ZONE 'UTC')::date; queued integer;
BEGIN
  PERFORM take_team_projection_turn();
  PERFORM pg_advisory_xact_lock(721630,16);
  INSERT INTO odds_history_dirty(group_id,day)
  SELECT DISTINCT sg.id,odds_history_day(g.kickoff,g.day)
  FROM championship c JOIN phase p ON p.championship_id=c.id
  JOIN stage_group sg ON sg.phase_id=p.id
  CROSS JOIN LATERAL odds_history_games(sg.id) g
  WHERE c.begins<=today AND c.ends>=today AND g.played AND odds_history_day(g.kickoff,g.day)<=today
    AND NOT EXISTS (SELECT FROM team_odds_history h
      WHERE (h.group_id,h.recorded_on)=(sg.id,odds_history_day(g.kickoff,g.day)))
  ORDER BY 1,2
  ON CONFLICT (group_id,day) DO NOTHING;
  GET DIAGNOSTICS queued=ROW_COUNT;
  RETURN queued;
END $$;

CREATE OR REPLACE FUNCTION public.refresh_odds_history() RETURNS integer
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
BEGIN
  PERFORM queue_missing_odds_history();
  RETURN stage_odds_history();
END $$;

REVOKE ALL ON FUNCTION public.flag_odds_history(), public.odds_history_day(timestamptz,date), public.odds_history_games(uuid),
  public.odds_history_payload(uuid,date),public.odds_history_strength(uuid,date),public.stage_odds_history(),public.complete_odds_history(),public.queue_missing_odds_history(),public.refresh_odds_history()
  FROM PUBLIC,anon,app_user;
GRANT EXECUTE ON FUNCTION public.stage_odds_history(),public.complete_odds_history(),public.refresh_odds_history() TO service;

SELECT public.queue_missing_odds_history();

-- tier: container
DO $$ DECLARE target text; BEGIN
  FOREACH target IN ARRAY ARRAY['odds_history_input','rating_request'] LOOP
    IF NOT EXISTS (SELECT FROM pg_publication_tables WHERE pubname='golaberto_cdc'
        AND schemaname='public' AND tablename=target) THEN
      EXECUTE format('ALTER PUBLICATION golaberto_cdc ADD TABLE public.%I',target);
    END IF;
  END LOOP;
END $$;
ALTER TABLE public.odds_history_input REPLICA IDENTITY FULL;
ALTER TABLE public.rating_request REPLICA IDENTITY FULL;
-- tier: any
COMMIT;
