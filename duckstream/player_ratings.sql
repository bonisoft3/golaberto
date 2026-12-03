CREATE TABLE source_championship(id VARCHAR, category_id VARCHAR);
CREATE TABLE source_phase(id VARCHAR, championship_id VARCHAR);
CREATE TABLE source_game(
 id VARCHAR, phase_id VARCHAR, home_id VARCHAR, away_id VARCHAR,
 home_field INTEGER, home_aet INTEGER, played BOOLEAN, utc TIMESTAMP(6),
 moment BIGINT, "date" VARCHAR, cutoff VARCHAR
);
CREATE TABLE source_team(id VARCHAR);
CREATE TABLE source_team_rating(team_id VARCHAR, measure_date VARCHAR, offense DOUBLE, defense DOUBLE);
CREATE TABLE source_player(id VARCHAR, position VARCHAR);
CREATE TABLE source_player_game(id VARCHAR, game_id VARCHAR, player_id VARCHAR, side VARCHAR,
 on_minute INTEGER, off_minute INTEGER, red BOOLEAN, additional_on INTEGER, additional_off INTEGER);
CREATE TABLE source_goal(id VARCHAR, game_id VARCHAR, player_id VARCHAR, side VARCHAR,
 minute INTEGER, penalty BOOLEAN, own_goal BOOLEAN);
CREATE LOCAL VIEW archive AS
 SELECT x.* FROM source_game x
 JOIN source_team h ON h.id=x.home_id
 JOIN source_team a ON a.id=x.away_id
 JOIN source_phase p ON p.id=x.phase_id
 JOIN source_championship c ON c.id=p.championship_id
 WHERE c.category_id IS NULL AND x.played;
CREATE LOCAL VIEW statistics_window AS SELECT MAX(utc) AS latest FROM archive;
CREATE LOCAL VIEW boundary AS
 SELECT MAX(w.latest) AS latest, MIN(x.cutoff) AS cutoff
 FROM statistics_window w LEFT JOIN archive x ON x.utc=w.latest;
CREATE LOCAL VIEW rated_teams AS
 SELECT DISTINCT r.team_id FROM source_team_rating r CROSS JOIN boundary b WHERE r.measure_date > b.cutoff;
CREATE LOCAL VIEW recent AS
 SELECT x.* FROM archive x
 JOIN rated_teams rh ON rh.team_id=x.home_id
 JOIN rated_teams ra ON ra.team_id=x.away_id
 CROSS JOIN boundary b WHERE x.utc > b.latest + INTERVAL '-1456' DAY;
CREATE LOCAL VIEW recent_teams AS
 SELECT home_id AS team_id FROM recent
 UNION
 SELECT away_id AS team_id FROM recent;
CREATE MATERIALIZED VIEW result_games AS
 SELECT id,home_id,away_id,home_field,home_aet,moment,"date" FROM recent;
CREATE MATERIALIZED VIEW result_cutoff AS SELECT cutoff AS since FROM boundary;
CREATE MATERIALIZED VIEW result_teams AS SELECT id FROM source_team;
CREATE MATERIALIZED VIEW result_players AS SELECT id FROM source_player;
CREATE MATERIALIZED VIEW result_team_ratings AS
 SELECT r.team_id,r.measure_date,r.offense,r.defense
 FROM source_team_rating r
 JOIN recent_teams t ON t.team_id=r.team_id
 CROSS JOIN boundary b
 WHERE r.measure_date > b.cutoff;
CREATE MATERIALIZED VIEW result_appearances AS
 SELECT pg.id,pg.game_id,pg.player_id,CASE WHEN pg.side='home' THEN x.home_id ELSE x.away_id END AS team_id,
 pg.on_minute AS "on",pg.off_minute AS "off",pg.red,COALESCE(p.position,'') AS position,
 pg.additional_on,pg.additional_off
 FROM source_player_game pg JOIN source_player p ON p.id=pg.player_id JOIN recent x ON x.id=pg.game_id
 WHERE pg.off_minute>0;
CREATE MATERIALIZED VIEW result_goals AS
 SELECT q.id AS __order,q.game_id,q.player_id,
 CASE WHEN (q.side='home')<>q.own_goal THEN x.home_id ELSE x.away_id END AS team_id,
 q.minute AS "time",q.penalty,q.own_goal
 FROM source_goal q JOIN source_player p ON p.id=q.player_id
 JOIN recent x ON x.id=q.game_id WHERE q.minute IS NOT NULL;
