-- Read day and ISO week from player_game (serialized with game.day updates via
-- FOR SHARE) so ORDER BY day DESC NULLS LAST, kickoff DESC NULLS LAST, id LIMIT N
-- walks player_game_latest_read_idx via incremental sort instead of joining a
-- player's full career before sorting, and omit unused stadium/referee joins.
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '60s';

-- Serialize with game and player_game writers in their established advisory-lock order.
SELECT public.take_team_projection_turn();

CREATE OR REPLACE FUNCTION player_game_day() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
  NEW.day := (SELECT day FROM game WHERE id = NEW.game_id FOR SHARE);
  RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION player_game_day() FROM PUBLIC, anon, app_user;

UPDATE player_game a SET day = g.day
FROM game g
WHERE g.id = a.game_id AND a.day IS DISTINCT FROM g.day;

CREATE OR REPLACE VIEW player_appearance WITH (security_invoker=true) AS
SELECT a.id,a.player_id,a.game_id,a.side,a.on_minute,a.off_minute,a.yellow,a.red,a.bench,
  a.day,a.day_display,g.kickoff,g.kickoff_local,g.played,g.played::text AS played_key,g.slug AS game_slug,
  g.phase_id,g.phase_name,g.championship_id,g.championship_name,g.championship_slug,
  g.category_id,g.category_key,g.round,g.round_key,
  (a.day-(extract(isodow FROM a.day)::integer-1)) AS week,
  (a.day-(extract(isodow FROM a.day)::integer-1))::text AS week_key,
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
CROSS JOIN LATERAL (
  SELECT g.kickoff,g.kickoff_local,g.played,g.slug,g.phase_id,p.name AS phase_name,
    p.championship_id,c.full_name AS championship_name,c.slug AS championship_slug,
    c.category_id,coalesce(c.category_id::text,'professional') AS category_key,
    g.round,coalesce(g.round::text,'') AS round_key,c.show_country,
    g.home_id,g.away_id,h.name AS home_name,aw.name AS away_name,
    h.country AS home_country,aw.country AS away_country,
    h.slug AS home_slug,aw.slug AS away_slug,
    g.home_score,g.away_score,g.home_aet,g.away_aet,g.home_pen,g.away_pen,
    h.logo_key AS home_logo_key,aw.logo_key AS away_logo_key
  FROM game g
  JOIN phase p ON p.id=g.phase_id
  JOIN championship c ON c.id=p.championship_id
  JOIN team h ON h.id=g.home_id
  JOIN team aw ON aw.id=g.away_id
  WHERE g.id=a.game_id
  OFFSET 0
) g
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

NOTIFY pgrst,'reload schema';
