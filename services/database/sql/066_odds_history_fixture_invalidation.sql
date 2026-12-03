SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '60s';
GRANT SELECT ON public.odds_history_input,public.rating_request TO service;

CREATE OR REPLACE FUNCTION public.invalidate_odds_history_groups(groups uuid[]) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE today date := (now() AT TIME ZONE 'UTC')::date;
BEGIN
  IF groups IS NULL THEN RETURN; END IF;
  PERFORM take_team_projection_turn();
  PERFORM pg_advisory_xact_lock(721630,16);
  IF NOT EXISTS (SELECT FROM odds_history_input WHERE group_id=ANY(groups))
     AND NOT EXISTS (SELECT FROM odds_history_replayed_day WHERE group_id=ANY(groups))
  THEN RETURN; END IF;
  DELETE FROM odds_history_input WHERE group_id=ANY(groups);
  INSERT INTO odds_history_dirty(group_id,day)
  SELECT DISTINCT group_id,day FROM (
    SELECT sg.id AS group_id,odds_history_day(g.kickoff,g.day) AS day
    FROM stage_group sg CROSS JOIN LATERAL odds_history_games(sg.id) g
    WHERE sg.id=ANY(groups) AND g.played AND odds_history_day(g.kickoff,g.day)<=today
    UNION ALL
    SELECT group_id,day FROM odds_history_replayed_day WHERE group_id=ANY(groups) AND day<=today
  ) days ORDER BY group_id,day
  ON CONFLICT(group_id,day) DO UPDATE SET revision=EXCLUDED.revision;
END $$;
REVOKE ALL ON FUNCTION public.invalidate_odds_history_groups(uuid[]) FROM PUBLIC,anon,app_user;

CREATE OR REPLACE FUNCTION public.flag_odds_history_fixture() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE previous game; current_game game; affected uuid[];
BEGIN
  IF TG_OP<>'INSERT' THEN previous:=OLD; END IF;
  IF TG_OP<>'DELETE' THEN current_game:=NEW; END IF;
  IF TG_OP='UPDATE' AND
    (OLD.phase_id,OLD.home_id,OLD.away_id,OLD.day,OLD.kickoff,OLD.home_field,OLD.sync_status,
      OLD.played OR coalesce(OLD.sync_status,'scheduled') NOT IN ('cancelled','abandoned','awarded'))
    IS NOT DISTINCT FROM
    (NEW.phase_id,NEW.home_id,NEW.away_id,NEW.day,NEW.kickoff,NEW.home_field,NEW.sync_status,
      NEW.played OR coalesce(NEW.sync_status,'scheduled') NOT IN ('cancelled','abandoned','awarded'))
  THEN RETURN NULL; END IF;

  SELECT array_agg(DISTINCT sg.id ORDER BY sg.id) INTO affected
  FROM stage_group sg JOIN team_group member ON member.group_id=sg.id
  WHERE (sg.phase_id=previous.phase_id AND member.team_id IN (previous.home_id,previous.away_id))
     OR (sg.phase_id=current_game.phase_id AND member.team_id IN (current_game.home_id,current_game.away_id));
  IF affected IS NULL THEN RETURN NULL; END IF;
  PERFORM invalidate_odds_history_groups(affected);
  RETURN NULL;
END $$;
DROP TRIGGER IF EXISTS game_odds_history_fixture ON public.game;
CREATE TRIGGER game_odds_history_fixture AFTER INSERT OR UPDATE OR DELETE ON public.game
FOR EACH ROW EXECUTE FUNCTION public.flag_odds_history_fixture();
REVOKE ALL ON FUNCTION public.flag_odds_history_fixture() FROM PUBLIC,anon,app_user;

CREATE OR REPLACE FUNCTION public.flag_odds_history_configuration() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_temp AS $$
DECLARE previous jsonb; current_row jsonb; groups uuid[];
BEGIN
  IF TG_OP<>'INSERT' THEN previous:=to_jsonb(OLD); END IF;
  IF TG_OP<>'DELETE' THEN current_row:=to_jsonb(NEW); END IF;
  IF TG_TABLE_NAME='team_group' THEN
    IF TG_OP='UPDATE' AND (previous->'group_id',previous->'team_id',previous->'bias',previous->'add_sub')
      IS NOT DISTINCT FROM (current_row->'group_id',current_row->'team_id',current_row->'bias',current_row->'add_sub') THEN RETURN NULL; END IF;
    groups:=ARRAY[(previous->>'group_id')::uuid,(current_row->>'group_id')::uuid];
  ELSIF TG_TABLE_NAME='zone' THEN
    IF TG_OP='UPDATE' AND (previous->'group_id',previous->'first',previous->'last',previous->'positions')
      IS NOT DISTINCT FROM (current_row->'group_id',current_row->'first',current_row->'last',current_row->'positions') THEN RETURN NULL; END IF;
    groups:=ARRAY[(previous->>'group_id')::uuid,(current_row->>'group_id')::uuid];
  ELSIF TG_TABLE_NAME='stage_group' THEN
    IF previous->'phase_id' IS NOT DISTINCT FROM current_row->'phase_id' THEN RETURN NULL; END IF;
    groups:=ARRAY[(current_row->>'id')::uuid];
  ELSIF TG_TABLE_NAME='phase' THEN
    IF previous->'championship_id' IS DISTINCT FROM current_row->'championship_id'
      AND (SELECT category_id IS NULL FROM championship WHERE id=(previous->>'championship_id')::uuid)
        IS DISTINCT FROM (SELECT category_id IS NULL FROM championship WHERE id=(current_row->>'championship_id')::uuid)
      AND EXISTS (SELECT FROM game WHERE phase_id=(current_row->>'id')::uuid AND played) THEN
      PERFORM invalidate_odds_history_ratings('-infinity');
    END IF;
    IF (previous->'championship_id',previous->'sort',previous->'bonus_points',previous->'bonus_points_threshold')
      IS NOT DISTINCT FROM (current_row->'championship_id',current_row->'sort',current_row->'bonus_points',current_row->'bonus_points_threshold') THEN RETURN NULL; END IF;
    SELECT array_agg(id) INTO groups FROM stage_group WHERE phase_id=(current_row->>'id')::uuid;
  ELSIF TG_TABLE_NAME='championship' THEN
    IF (previous->>'category_id' IS NULL) IS DISTINCT FROM (current_row->>'category_id' IS NULL)
      AND EXISTS (SELECT FROM game g JOIN phase p ON p.id=g.phase_id
        WHERE p.championship_id=(current_row->>'id')::uuid AND g.played) THEN
      PERFORM invalidate_odds_history_ratings('-infinity');
    END IF;
    IF (previous->'point_win',previous->'point_draw',previous->'point_loss')
      IS NOT DISTINCT FROM (current_row->'point_win',current_row->'point_draw',current_row->'point_loss') THEN RETURN NULL; END IF;
    SELECT array_agg(sg.id) INTO groups FROM stage_group sg JOIN phase p ON p.id=sg.phase_id
      WHERE p.championship_id=(current_row->>'id')::uuid;
  ELSE RAISE EXCEPTION 'unexpected odds history configuration table';
  END IF;
  PERFORM invalidate_odds_history_groups(groups);
  RETURN NULL;
END $$;
DROP TRIGGER IF EXISTS team_group_odds_history_config ON public.team_group;
CREATE TRIGGER team_group_odds_history_config AFTER INSERT OR UPDATE OR DELETE ON public.team_group
FOR EACH ROW EXECUTE FUNCTION public.flag_odds_history_configuration();
DROP TRIGGER IF EXISTS zone_odds_history_config ON public.zone;
CREATE TRIGGER zone_odds_history_config AFTER INSERT OR UPDATE OR DELETE ON public.zone
FOR EACH ROW EXECUTE FUNCTION public.flag_odds_history_configuration();
DROP TRIGGER IF EXISTS stage_group_odds_history_config ON public.stage_group;
CREATE TRIGGER stage_group_odds_history_config AFTER UPDATE ON public.stage_group
FOR EACH ROW EXECUTE FUNCTION public.flag_odds_history_configuration();
DROP TRIGGER IF EXISTS phase_odds_history_config ON public.phase;
CREATE TRIGGER phase_odds_history_config AFTER UPDATE ON public.phase
FOR EACH ROW EXECUTE FUNCTION public.flag_odds_history_configuration();
DROP TRIGGER IF EXISTS championship_odds_history_config ON public.championship;
CREATE TRIGGER championship_odds_history_config AFTER UPDATE ON public.championship
FOR EACH ROW EXECUTE FUNCTION public.flag_odds_history_configuration();
REVOKE ALL ON FUNCTION public.flag_odds_history_configuration() FROM PUBLIC,anon,app_user;
