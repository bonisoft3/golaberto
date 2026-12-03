SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '60s';

ALTER TABLE public.player_game
  ADD COLUMN IF NOT EXISTS additional_on integer CHECK (additional_on >= 0 AND additional_on <= 130),
  ADD COLUMN IF NOT EXISTS additional_off integer CHECK (additional_off >= 0 AND additional_off <= 130);

DO $$ BEGIN
  IF NOT EXISTS (SELECT FROM pg_constraint WHERE conrelid='public.player_game'::regclass AND conname='player_game_additional_stint') THEN
    ALTER TABLE public.player_game ADD CONSTRAINT player_game_additional_stint CHECK (
      (additional_on IS NULL) = (additional_off IS NULL) AND (additional_on IS NULL OR
        (NOT bench AND off_minute IS NOT NULL AND on_minute < off_minute AND off_minute < additional_on AND additional_on < additional_off)));
  END IF;
END $$;

CREATE OR REPLACE VIEW player_appearance WITH (security_invoker=true) AS
SELECT a.id,a.player_id,a.game_id,a.side,a.on_minute,a.off_minute,a.yellow,a.red,a.bench,
  g.day,g.day_display,g.kickoff,g.kickoff_local,g.played,g.played::text AS played_key,g.slug AS game_slug,
  g.phase_id,g.phase_name,g.championship_id,g.championship_name,g.championship_slug,
  g.category_id,g.category_key,g.round,g.round_key,g.week,g.week_key,
  CASE WHEN a.side='home' THEN g.home_id ELSE g.away_id END AS team_id,
  CASE WHEN a.side='home' THEN g.home_name ELSE g.away_name END AS team_name,
  CASE WHEN a.side='home' THEN g.home_slug ELSE g.away_slug END AS team_slug,
  g.home_id,g.away_id,g.home_name,g.away_name,g.home_country,g.away_country,g.show_country,
  g.home_score,g.away_score,g.home_aet,g.away_aet,g.home_pen,g.away_pen,
  duration.minutes,a.off_rating,a.def_rating,metric.contribution,
  CASE WHEN duration.minutes>0 THEN metric.contribution*90/duration.minutes END AS contribution_per90,
  scored.goals,scored.penalties,scored.own_goals,
  CASE WHEN duration.minutes>0 THEN scored.goals*90.0/duration.minutes END::double precision AS goals_per90,
  NULL::bigint AS txid,'public:'::text AS scope_id,
  g.home_logo_key,g.away_logo_key,a.additional_on,a.additional_off
FROM player_game a
CROSS JOIN LATERAL (SELECT * FROM game_archive g WHERE g.id=a.game_id OFFSET 0) g
CROSS JOIN LATERAL (SELECT CASE WHEN NOT g.played OR a.bench THEN 0
  ELSE greatest(0,coalesce(a.off_minute,greatest(a.on_minute,90))-a.on_minute)
    +coalesce(a.additional_off-a.additional_on,0) END AS minutes) duration
CROSS JOIN LATERAL (SELECT CASE WHEN a.off_rating IS NOT NULL OR a.def_rating IS NOT NULL
  THEN coalesce(a.off_rating,0)+coalesce(a.def_rating,0) END AS contribution) metric
CROSS JOIN LATERAL (
  SELECT count(*) FILTER (WHERE NOT own_goal)::integer AS goals,
    count(*) FILTER (WHERE penalty AND NOT own_goal)::integer AS penalties,
    count(*) FILTER (WHERE own_goal)::integer AS own_goals
  FROM goal WHERE player_id=a.player_id AND game_id=a.game_id
) scored;

CREATE OR REPLACE FUNCTION refresh_player_stats() RETURNS void
LANGUAGE plpgsql SET search_path = public, pg_temp SET work_mem = '1MB' SET hash_mem_multiplier = 1 AS $$
BEGIN
  PERFORM take_team_projection_turn();
  WITH events AS (
    SELECT p.championship_id,a.player_id,CASE WHEN a.side='home' THEN g.home_id ELSE g.away_id END AS team_id,
      CASE WHEN a.bench THEN 0 ELSE 1 END AS played,
      CASE WHEN NOT a.bench AND a.on_minute=0 THEN 1 ELSE 0 END AS started,
      CASE WHEN NOT a.bench AND a.on_minute>0 THEN 1 ELSE 0 END AS came_on,
      CASE WHEN a.bench THEN 1 ELSE 0 END AS bench,
      CASE WHEN a.bench THEN 0 ELSE greatest(COALESCE(a.off_minute,greatest(a.on_minute,90))-a.on_minute,0)
        +COALESCE(a.additional_off-a.additional_on,0) END AS minutes,
      0 AS goals,0 AS penalties,0 AS own_goals,CASE WHEN a.yellow THEN 1 ELSE 0 END AS yellow,CASE WHEN a.red THEN 1 ELSE 0 END AS red
    FROM player_game a JOIN game g ON g.id=a.game_id JOIN phase p ON p.id=g.phase_id
    UNION ALL
    SELECT p.championship_id,q.player_id,CASE WHEN (q.side='home') <> q.own_goal THEN g.home_id ELSE g.away_id END,
      0,0,0,0,0,CASE WHEN q.own_goal THEN 0 ELSE 1 END,CASE WHEN q.penalty AND NOT q.own_goal THEN 1 ELSE 0 END,
      CASE WHEN q.own_goal THEN 1 ELSE 0 END,0,0
    FROM goal q JOIN game g ON g.id=q.game_id JOIN phase p ON p.id=g.phase_id
  ), counters AS (
    SELECT championship_id,player_id,team_id,sum(played) AS played,sum(started) AS started,sum(came_on) AS came_on,
      sum(bench) AS bench,sum(minutes) AS minutes,sum(goals) AS goals,sum(penalties) AS penalties,
      sum(own_goals) AS own_goals,sum(yellow) AS yellow,sum(red) AS red
    FROM events GROUP BY championship_id,player_id,team_id
  ), selected AS MATERIALIZED (
    SELECT s.championship_id::text || ':' || s.team_id::text || ':' || s.player_id::text AS id,
      s.*,p.name AS player_name,COALESCE(p.position,'') AS position,c.full_name AS championship_name,t.name AS team_name
    FROM counters s JOIN player p ON p.id=s.player_id JOIN team t ON t.id=s.team_id JOIN championship c ON c.id=s.championship_id
  ), removed AS (
    DELETE FROM player_stat sink WHERE NOT EXISTS (SELECT 1 FROM selected s WHERE s.id=sink.id)
  )
  INSERT INTO player_stat AS sink (id,championship_id,team_id,player_id,player_name,position,played,started,came_on,bench,
    minutes,goals,penalties,own_goals,yellow,red,championship_name,team_name)
  SELECT id,championship_id,team_id,player_id,player_name,position,played,started,came_on,bench,
    minutes,goals,penalties,own_goals,yellow,red,championship_name,team_name FROM selected incoming
  WHERE NOT EXISTS (SELECT 1 FROM player_stat existing WHERE existing.id=incoming.id
    AND (existing.championship_id,existing.team_id,existing.player_id,existing.player_name,existing.position,existing.played,existing.started,existing.came_on,
    existing.bench,existing.minutes,existing.goals,existing.penalties,existing.own_goals,existing.yellow,existing.red,existing.championship_name,existing.team_name)
    IS NOT DISTINCT FROM (incoming.championship_id,incoming.team_id,incoming.player_id,incoming.player_name,incoming.position,
    incoming.played,incoming.started,incoming.came_on,incoming.bench,incoming.minutes,incoming.goals,incoming.penalties,
    incoming.own_goals,incoming.yellow,incoming.red,incoming.championship_name,incoming.team_name))
  ON CONFLICT(id) DO UPDATE SET championship_id=EXCLUDED.championship_id,team_id=EXCLUDED.team_id,player_id=EXCLUDED.player_id,
    player_name=EXCLUDED.player_name,position=EXCLUDED.position,played=EXCLUDED.played,started=EXCLUDED.started,
    came_on=EXCLUDED.came_on,bench=EXCLUDED.bench,minutes=EXCLUDED.minutes,goals=EXCLUDED.goals,penalties=EXCLUDED.penalties,
    own_goals=EXCLUDED.own_goals,yellow=EXCLUDED.yellow,red=EXCLUDED.red,championship_name=EXCLUDED.championship_name,team_name=EXCLUDED.team_name
  WHERE (sink.championship_id,sink.team_id,sink.player_id,sink.player_name,sink.position,sink.played,sink.started,sink.came_on,
    sink.bench,sink.minutes,sink.goals,sink.penalties,sink.own_goals,sink.yellow,sink.red,sink.championship_name,sink.team_name)
    IS DISTINCT FROM (EXCLUDED.championship_id,EXCLUDED.team_id,EXCLUDED.player_id,EXCLUDED.player_name,EXCLUDED.position,
    EXCLUDED.played,EXCLUDED.started,EXCLUDED.came_on,EXCLUDED.bench,EXCLUDED.minutes,EXCLUDED.goals,EXCLUDED.penalties,
    EXCLUDED.own_goals,EXCLUDED.yellow,EXCLUDED.red,EXCLUDED.championship_name,EXCLUDED.team_name);
END $$;

CREATE OR REPLACE VIEW match_lineup WITH (security_invoker=true) AS
SELECT appearance.id,appearance.game_id,appearance.player_id,appearance.side,
  appearance.on_minute,appearance.off_minute,appearance.yellow,appearance.red,appearance.bench,
  player.name AS player_name,player.position,player.slug AS player_slug,
  appearance.off_rating,appearance.def_rating,
  coalesce(appearance.off_rating,0)+coalesce(appearance.def_rating,0) AS contribution,
  appearance.txid,appearance.scope_id,appearance.additional_on,appearance.additional_off
FROM player_game appearance JOIN player ON player.id=appearance.player_id;

NOTIFY pgrst,'reload schema';
