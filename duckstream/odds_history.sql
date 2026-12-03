CREATE TABLE source_odds_history_input(id VARCHAR, day VARCHAR, captured_at VARCHAR, payload VARCHAR);
CREATE MATERIALIZED VIEW result_requests AS
 SELECT id,day,captured_at,payload FROM source_odds_history_input;
