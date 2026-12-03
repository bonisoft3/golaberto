SET lock_timeout='5s';
SET statement_timeout='120s';
ALTER TABLE sofa.source ADD COLUMN IF NOT EXISTS fixture_policy text NOT NULL DEFAULT 'review'
  CHECK(fixture_policy IN ('review','single_round'));
CREATE TABLE IF NOT EXISTS sofa.supersession (
  external_id text PRIMARY KEY CHECK(external_id ~ '^[1-9][0-9]*$'),
  source_id uuid NOT NULL REFERENCES sofa.source(id),
  canonical_external_id text NOT NULL CHECK(canonical_external_id ~ '^[1-9][0-9]*$'),
  evidence jsonb NOT NULL, created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  CHECK(external_id<>canonical_external_id)
);
CREATE TABLE IF NOT EXISTS sofa.fixture_observation (
  source_id uuid NOT NULL REFERENCES sofa.source(id), external_id text NOT NULL,
  snapshot jsonb NOT NULL, PRIMARY KEY(source_id,external_id)
);

CREATE OR REPLACE FUNCTION sofa.fixture_key(e jsonb) RETURNS jsonb
LANGUAGE sql IMMUTABLE SET search_path=sofa,public,pg_temp AS $$
 SELECT CASE WHEN e->>'season_id' ~ '^[1-9][0-9]*$' AND e->>'unique_tournament_id' ~ '^[1-9][0-9]*$'
   AND e->>'stage_id' ~ '^[1-9][0-9]*$' AND nullif(e->>'stage_key','') IS NOT NULL
   AND e->>'stage_key'<>'None' AND jsonb_typeof(e->'round_key')='number' AND e->>'round_key' ~ '^[1-9][0-9]*$'
   AND e->>'home_external_id' ~ '^[1-9][0-9]*$' AND e->>'away_external_id' ~ '^[1-9][0-9]*$'
   AND e->>'home_external_id'<>e->>'away_external_id'
   AND coalesce(e->>'replay','false')='false' AND coalesce(e->>'is_replay','false')='false'
   AND e->>'leg' IS NULL AND e->>'replay_id' IS NULL AND e->>'previous_leg_event_id' IS NULL
 THEN jsonb_build_array(e->>'unique_tournament_id',e->>'season_id',e->>'stage_key',e->'round_key',e->>'home_external_id',e->>'away_external_id') END
$$;

CREATE OR REPLACE FUNCTION sofa.fixture_candidate(a jsonb,b jsonb) RETURNS boolean
LANGUAGE sql IMMUTABLE SET search_path=sofa,public,pg_temp AS $$
 SELECT coalesce(a->>'external_id'<>b->>'external_id'
   AND ((a->>'home_external_id'=b->>'home_external_id' AND a->>'away_external_id'=b->>'away_external_id')
     OR (a->>'_home_id'=b->>'_home_id' AND a->>'_away_id'=b->>'_away_id'))
   AND (a->>'stage_key' IS NULL OR b->>'stage_key' IS NULL OR a->>'stage_key'=b->>'stage_key')
   AND (a->>'stage_key'=b->>'stage_key' OR a->>'_phase_id' IS NULL OR b->>'_phase_id' IS NULL OR a->>'_phase_id'=b->>'_phase_id')
   AND (coalesce(a->>'round_key',a->>'_round') IS NULL OR coalesce(b->>'round_key',b->>'_round') IS NULL
     OR coalesce(a->>'round_key',a->>'_round')=coalesce(b->>'round_key',b->>'_round')),false)
$$;

CREATE OR REPLACE FUNCTION sofa.pristine_fixture(p_source uuid,p_external text,p_game uuid) RETURNS boolean
LANGUAGE plpgsql SET search_path=sofa,public,pg_temp AS $$
DECLARE current_row jsonb; base jsonb; dependency record; occupied boolean;
BEGIN
 SELECT to_jsonb(g) INTO current_row FROM public.game g WHERE id=p_game;
 SELECT fields INTO base FROM sofa.baseline WHERE table_name='game' AND local_id=p_game AND source_id=p_source AND NOT removed;
 IF current_row IS NULL OR base IS NULL OR NOT base ?& ARRAY['phase_id','home_id','away_id','day']
   OR NOT EXISTS(SELECT 1 FROM sofa.binding WHERE entity_kind='game' AND external_id=p_external AND local_id=p_game AND state='confirmed' AND provenance='sofascore')
   OR current_row->>'sync_status' IS DISTINCT FROM 'postponed' OR current_row->'played'<>'false'::jsonb
   OR EXISTS(SELECT 1 FROM jsonb_each(base) f WHERE current_row->f.key IS DISTINCT FROM f.value)
   OR current_row->>'created_by' IS NOT NULL OR current_row->>'updated_by' IS NOT NULL
   OR current_row->>'stadium_id' IS NOT NULL OR current_row->>'referee_id' IS NOT NULL OR current_row->>'attendance' IS NOT NULL
   OR current_row->>'home_field'<>'left'
   OR EXISTS(SELECT 1 FROM public.game_change WHERE game_id=p_game) THEN RETURN false; END IF;
 FOR dependency IN
   SELECT c.conrelid::regclass AS relation,a.attname AS column_name
   FROM pg_constraint c JOIN pg_attribute a ON a.attrelid=c.conrelid AND a.attnum=ANY(c.conkey)
   WHERE c.contype='f' AND c.confrelid='public.game'::regclass
     AND NOT EXISTS(SELECT 1 FROM pg_class t JOIN pg_namespace n ON n.oid=t.relnamespace
       WHERE t.oid=c.conrelid AND n.nspname='public' AND t.relname IN
         ('game_importance','game_card','home_game_card','matches_game_card','team_game','match_probability'))
 LOOP
   EXECUTE format('SELECT EXISTS(SELECT 1 FROM %s WHERE %I=$1)',dependency.relation,dependency.column_name) INTO occupied USING p_game;
   IF occupied THEN RETURN false; END IF;
 END LOOP;
 RETURN true;
END $$;

CREATE OR REPLACE FUNCTION sofa.retired_fixture_resource(p_resource sofa.resource) RETURNS boolean
LANGUAGE sql STABLE SET search_path=sofa,public,pg_temp AS $$
 SELECT p_resource.family IN ('event','lineups','incidents')
  AND EXISTS(SELECT 1 FROM sofa.supersession retired
    WHERE retired.source_id=p_resource.source_id AND retired.external_id=split_part(p_resource.resource_key,'/',2))
$$;

CREATE OR REPLACE FUNCTION sofa.reconcile_fixtures(p_source uuid,p_events jsonb,p_apply boolean) RETURNS jsonb
LANGUAGE plpgsql SET search_path=sofa,public,pg_temp AS $$
DECLARE source_row sofa.source; events jsonb; item jsonb; candidates jsonb; old_event jsonb; canonical jsonb;
  old_id text; canonical_id text; old_game uuid; canonical_game uuid; why text; evidence jsonb; obsolete jsonb;
  superseded jsonb:='[]'; blocked jsonb:='[]'; decisions jsonb:='[]'; seen jsonb:='[]'; ids jsonb;
BEGIN
 IF jsonb_typeof(p_events) IS DISTINCT FROM 'array' THEN RAISE EXCEPTION 'invalid event batch'; END IF;
 IF p_apply THEN
   PERFORM 1 FROM sofa.control WHERE id FOR UPDATE;
   PERFORM public.take_team_projection_turn();
   PERFORM pg_advisory_xact_lock(hashtextextended('sofa-source:'||p_source::text,0));
 END IF;
 SELECT * INTO source_row FROM sofa.source WHERE id=p_source;
 IF NOT FOUND THEN RAISE EXCEPTION 'unknown SofaScore source'; END IF;
 FOR item IN SELECT value FROM jsonb_array_elements(p_events) LOOP
   IF jsonb_typeof(item) IS DISTINCT FROM 'object' OR coalesce(item->>'external_id','') !~ '^[1-9][0-9]*$' THEN RAISE EXCEPTION 'invalid event identity'; END IF;
   IF (item->>'season_id' IS NOT NULL AND item->>'season_id'<>source_row.season_id::text)
     OR (item->>'unique_tournament_id' IS NOT NULL AND item->>'unique_tournament_id'<>source_row.unique_tournament_id::text)
     OR EXISTS(SELECT 1 FROM sofa.event WHERE external_id=item->>'external_id' AND source_id<>p_source)
     OR EXISTS(SELECT 1 FROM sofa.supersession WHERE external_id=item->>'external_id' AND source_id<>p_source)
     OR EXISTS(SELECT 1 FROM sofa.binding b JOIN public.game g ON g.id=b.local_id JOIN public.phase p ON p.id=g.phase_id
       WHERE b.entity_kind='game' AND b.external_id=item->>'external_id' AND p.championship_id<>source_row.championship_id)
     THEN RAISE EXCEPTION 'event outside SofaScore source'; END IF;
 END LOOP;
 IF EXISTS(SELECT 1 FROM jsonb_array_elements(p_events) e GROUP BY e->>'external_id' HAVING count(*)>1) THEN RAISE EXCEPTION 'duplicate event identity in batch'; END IF;
 IF p_apply THEN
   INSERT INTO sofa.fixture_observation(source_id,external_id,snapshot)
     SELECT p_source,e->>'external_id',e FROM jsonb_array_elements(p_events) e
     ON CONFLICT(source_id,external_id) DO UPDATE SET snapshot=sofa.fixture_observation.snapshot||EXCLUDED.snapshot
     WHERE sofa.fixture_observation.snapshot IS DISTINCT FROM sofa.fixture_observation.snapshot||EXCLUDED.snapshot;
 END IF;
 WITH raw AS (
   SELECT e.external_id,e.snapshot,1 AS priority FROM sofa.event e WHERE e.source_id=p_source
   UNION ALL SELECT b.external_id,jsonb_build_object('external_id',b.external_id),0 FROM sofa.binding b
     JOIN public.game g ON g.id=b.local_id JOIN public.phase p ON p.id=g.phase_id
     WHERE b.entity_kind='game' AND b.state='confirmed' AND p.championship_id=source_row.championship_id
   UNION ALL SELECT 'local:'||g.id::text,jsonb_build_object('external_id','local:'||g.id::text,'_game_id',g.id),0
     FROM public.game g JOIN public.phase p ON p.id=g.phase_id
     WHERE p.championship_id=source_row.championship_id AND NOT EXISTS(SELECT 1 FROM sofa.binding b WHERE b.entity_kind='game' AND b.local_id=g.id AND b.state='confirmed')
   UNION ALL SELECT e.external_id,e.snapshot,2 FROM sofa.fixture_observation e WHERE e.source_id=p_source
   UNION ALL SELECT e->>'external_id',coalesce((SELECT o.snapshot FROM sofa.fixture_observation o WHERE o.source_id=p_source AND o.external_id=e->>'external_id'),'{}'::jsonb)||e,3 FROM jsonb_array_elements(p_events) e
 ), chosen AS (SELECT DISTINCT ON(external_id) external_id,snapshot FROM raw ORDER BY external_id,priority DESC)
 SELECT coalesce(jsonb_agg(c.snapshot || jsonb_build_object('external_id',c.external_id,
   '_game_id',g.id,'_played',coalesce(g.played,false),'_confirmed',b.local_id IS NOT NULL AND g.id IS NOT NULL,'_sync_status',g.sync_status,'_round',g.round,'_phase_id',coalesce(g.phase_id,sb.phase_id),
   '_home_id',coalesce(g.home_id,h.local_id),'_away_id',coalesce(g.away_id,a.local_id),
   '_mapping_conflict',(g.id IS NOT NULL AND (g.phase_id IS DISTINCT FROM sb.phase_id OR g.home_id IS DISTINCT FROM h.local_id OR g.away_id IS DISTINCT FROM a.local_id))) ORDER BY c.external_id),'[]') INTO events
 FROM chosen c LEFT JOIN sofa.binding b ON b.entity_kind='game' AND b.external_id=c.external_id AND b.state='confirmed'
 LEFT JOIN public.game g ON g.id=coalesce(b.local_id,CASE WHEN c.external_id LIKE 'local:%' THEN substr(c.external_id,7)::uuid END)
 LEFT JOIN sofa.stage_binding sb ON sb.source_id=p_source AND sb.stage_key=c.snapshot->>'stage_key'
 LEFT JOIN sofa.binding h ON h.entity_kind='team' AND h.external_id=c.snapshot->>'home_external_id' AND h.state='confirmed'
 LEFT JOIN sofa.binding a ON a.entity_kind='team' AND a.external_id=c.snapshot->>'away_external_id' AND a.state='confirmed'
 WHERE NOT EXISTS(SELECT 1 FROM sofa.supersession s WHERE s.external_id=c.external_id);
 SELECT coalesce(jsonb_agg(external_id ORDER BY external_id),'[]') INTO superseded FROM sofa.supersession WHERE source_id=p_source;
 FOR item IN SELECT ev.value FROM jsonb_array_elements(events) ev
   WHERE p_events='[]'::jsonb OR EXISTS(SELECT 1 FROM jsonb_array_elements(p_events) incoming WHERE incoming.value->>'external_id'=ev.value->>'external_id') LOOP
   IF seen ? (item->>'external_id') THEN CONTINUE; END IF;
   SELECT coalesce(jsonb_agg(e ORDER BY e->>'external_id'),'[]') INTO candidates FROM jsonb_array_elements(events) e
     WHERE e->>'external_id'=item->>'external_id' OR sofa.fixture_candidate(item,e);
   IF jsonb_array_length(candidates)=1 THEN CONTINUE; END IF;
   SELECT jsonb_agg(e->>'external_id' ORDER BY e->>'external_id') INTO ids FROM jsonb_array_elements(candidates) e;
   seen:=seen||ids;
   IF EXISTS(SELECT 1 FROM jsonb_array_elements(candidates) e WHERE sofa.fixture_key(e) IS NULL)
     AND NOT EXISTS(SELECT 1 FROM jsonb_array_elements(candidates) e WHERE e->'_confirmed' IS DISTINCT FROM 'true'::jsonb
       OR e->>'status'='postponed' OR e->>'_sync_status'='postponed') THEN CONTINUE; END IF;
   old_event:=NULL; canonical:=NULL; why:=NULL;
   IF source_row.fixture_policy<>'single_round' THEN why:='competition fixture uniqueness is not configured';
   ELSIF EXISTS(SELECT 1 FROM jsonb_array_elements(candidates) e WHERE sofa.fixture_key(e) IS NULL OR sofa.fixture_key(e) IS DISTINCT FROM sofa.fixture_key(item) OR e->>'season_id'<>source_row.season_id::text OR e->>'unique_tournament_id'<>source_row.unique_tournament_id::text) THEN why:='fixture identity metadata requires review';
   ELSIF EXISTS(SELECT 1 FROM jsonb_array_elements(candidates) e WHERE e->'_mapping_conflict'='true'::jsonb) THEN why:='bound fixture conflicts with stage or teams';
   ELSE
     SELECT coalesce(jsonb_agg(e),'[]') INTO obsolete FROM jsonb_array_elements(candidates) e WHERE e->>'status'='postponed' AND e->'_played'='false'::jsonb AND coalesce(e->>'played','false')='false';
     IF jsonb_array_length(obsolete)<>jsonb_array_length(candidates)-1 THEN why:='replacement requires postponed fixtures and one active fixture';
     ELSE
       SELECT e INTO canonical FROM jsonb_array_elements(candidates) e WHERE e->>'status' IN ('scheduled','in_progress','finished') OR e->'_played'='true'::jsonb;
       IF canonical IS NULL THEN why:='replacement requires postponed fixtures and one active fixture'; END IF;
     END IF;
   END IF;
   IF why IS NULL THEN
     canonical_id:=canonical->>'external_id'; canonical_game:=(canonical->>'_game_id')::uuid;
     IF p_apply THEN PERFORM 1 FROM public.game WHERE id IN (SELECT (e->>'_game_id')::uuid FROM jsonb_array_elements(candidates) e) ORDER BY id FOR UPDATE; END IF;
     FOR old_event IN SELECT value FROM jsonb_array_elements(obsolete) LOOP
       old_game:=(old_event->>'_game_id')::uuid;
       IF old_game IS NOT NULL AND NOT sofa.pristine_fixture(p_source,old_event->>'external_id',old_game) THEN why:='postponed fixture has unowned or edited facts'; END IF;
     END LOOP;
   END IF;
   evidence:=jsonb_build_object('external_ids',ids,'fixture_key',sofa.fixture_key(item),'canonical_external_id',CASE WHEN why IS NULL THEN canonical_id END);
   IF why IS NOT NULL THEN
     blocked:=blocked||ids;
     decisions:=decisions||jsonb_build_array(evidence||jsonb_build_object('action','review','reason',why));
     IF p_apply THEN
       FOR old_id IN SELECT jsonb_array_elements_text(ids) LOOP PERFORM sofa.review_item(p_source,'game',old_id,why,evidence); END LOOP;
     END IF;
     CONTINUE;
   END IF;
   FOR old_event IN SELECT value FROM jsonb_array_elements(obsolete) LOOP
     old_id:=old_event->>'external_id'; old_game:=(old_event->>'_game_id')::uuid;
     superseded:=superseded||jsonb_build_array(old_id);
     decisions:=decisions||jsonb_build_array(evidence||jsonb_build_object('action','supersede','obsolete_external_id',old_id));
     IF NOT p_apply THEN CONTINUE; END IF;
     IF old_game IS NOT NULL THEN
       IF canonical_game IS NULL THEN
         UPDATE sofa.binding SET external_id=canonical_id,evidence=sofa.binding.evidence||jsonb_build_object('supersedes',old_id) WHERE entity_kind='game' AND external_id=old_id;
         canonical_game:=old_game;
       ELSE
         DELETE FROM sofa.binding WHERE entity_kind='game' AND external_id=old_id;
         DELETE FROM public.game WHERE id=old_game;
         UPDATE sofa.baseline SET removed=true WHERE table_name='game' AND local_id=old_game;
       END IF;
     END IF;
     INSERT INTO sofa.supersession(source_id,external_id,canonical_external_id,evidence) VALUES(p_source,old_id,canonical_id,evidence||jsonb_build_object('obsolete_event',
       old_event - ARRAY['_game_id','_played','_confirmed','_sync_status','_round','_phase_id','_home_id','_away_id','_mapping_conflict']));
     UPDATE sofa.supersession SET canonical_external_id=canonical_id WHERE source_id=p_source AND canonical_external_id=old_id;
     DELETE FROM sofa.event WHERE source_id=p_source AND external_id=old_id;
     PERFORM sofa.tell(r.id,'stopped','{}') FROM sofa.resource r WHERE sofa.retired_fixture_resource(r)
       AND r.source_id=p_source AND split_part(r.resource_key,'/',2)=old_id;
   END LOOP;
 END LOOP;
 RETURN jsonb_build_object('superseded',(SELECT coalesce(jsonb_agg(DISTINCT e),'[]') FROM jsonb_array_elements(superseded) e),
   'blocked',(SELECT coalesce(jsonb_agg(DISTINCT e),'[]') FROM jsonb_array_elements(blocked) e),'decisions',decisions);
END $$;

CREATE OR REPLACE FUNCTION sofa.audit_duplicates(p_source uuid,p_apply boolean DEFAULT false) RETURNS jsonb
LANGUAGE sql SET search_path=sofa,public,pg_temp AS $$
 SELECT sofa.reconcile_fixtures(p_source,'[]'::jsonb,p_apply)
$$;

CREATE OR REPLACE FUNCTION sofa.event_context(p_source sofa.source,p_events jsonb) RETURNS jsonb
LANGUAGE plpgsql STABLE SET search_path=sofa,public,pg_temp AS $$
DECLARE v_ids jsonb; v_ctx jsonb;
BEGIN
 SELECT coalesce(jsonb_agg(DISTINCT id),'[]') INTO v_ids FROM jsonb_array_elements(p_events) e,
  LATERAL (VALUES (e->>'external_id'),(e->>'home_external_id'),(e->>'away_external_id')) v(id) WHERE id IS NOT NULL;
 v_ctx := jsonb_build_object(
  'bindings',(SELECT coalesce(jsonb_agg(jsonb_build_object('kind',b.entity_kind,'external_id',b.external_id,'local_id',b.local_id)),'[]')
   FROM sofa.binding b WHERE b.state='confirmed' AND b.entity_kind IN ('team','game') AND v_ids ? b.external_id),
  'stages',(SELECT coalesce(jsonb_object_agg(stage_key,phase_id),'{}') FROM sofa.stage_binding WHERE source_id=p_source.id),
  'games',(SELECT coalesce(jsonb_agg(jsonb_build_object('id',g.id,'external_id',b.external_id,'phase_id',g.phase_id,
     'home_id',g.home_id,'away_id',g.away_id,'played',g.played,'sync_status',g.sync_status)),'[]')
   FROM game g JOIN phase p ON p.id=g.phase_id
   LEFT JOIN sofa.binding b ON b.entity_kind='game' AND b.local_id=g.id AND b.state='confirmed'
   WHERE p.championship_id=p_source.championship_id));
 RETURN v_ctx;
END $$;

CREATE OR REPLACE FUNCTION sofa.receive_events(p_src sofa.source,p_res sofa.resource,p_request uuid,p_body jsonb,p_now timestamptz)
RETURNS jsonb LANGUAGE plpgsql SET search_path=sofa,public,pg_temp SET timezone='UTC' AS $$
DECLARE
 v_raw jsonb; v_events jsonb; v_ctx jsonb; v_reconciled jsonb; v_patch jsonb; v_event jsonb; v_result jsonb;
 v_saved sofa.event; v_eligible boolean; v_kickoff timestamptz; v_accepted text[] := '{}'; v_changed boolean; v_queue boolean;
 v_kept jsonb; v_pending jsonb := '[]'; v_unresolved boolean := false; v_meta jsonb := p_res.meta;
 v_detail text; v_key text; v_page integer; v_detail_id uuid;
 v_replacement jsonb; v_input jsonb;
BEGIN
 v_raw := CASE p_res.family WHEN 'round' THEN p_body->'events' ELSE jsonb_build_array(p_body->'event') END;
 v_events := public.fn_sofascore_normalize(jsonb_build_object('kind','events','payload',jsonb_build_object('events',v_raw)));
 SELECT coalesce(jsonb_agg(e || jsonb_build_object('day',sofa.event_day(e)) ||
  jsonb_strip_nulls(jsonb_build_object(
   'replay',raw->'replay','is_replay',raw->'is_replay','replay_id',raw->'replay_id',
   'leg',coalesce(raw->'leg',raw->'roundInfo'->'leg'),'previous_leg_event_id',raw->'previousLegEventId')) ORDER BY n),'[]') INTO v_events
 FROM jsonb_array_elements(v_events) WITH ORDINALITY x(e,n)
 CROSS JOIN LATERAL (SELECT v_raw->(n::integer-1) AS raw) AS observed;
 v_ctx := sofa.event_context(p_src,v_events);
 v_input := jsonb_build_object('family',p_res.family,
  'source',jsonb_build_object('unique_tournament_id',p_src.unique_tournament_id,'season_id',p_src.season_id,'event_scope',p_src.event_scope),
  'requested_event',CASE WHEN p_res.family='event' THEN nullif(split_part(p_res.resource_key,'/',2),'') END,
  'raw_events',v_raw,'events',v_events,'ctx',v_ctx);
 v_reconciled := public.fn_sofascore_reconcile(v_input);
 IF v_reconciled->'events'<>'[]'::jsonb THEN
  v_replacement := sofa.reconcile_fixtures(p_src.id,v_reconciled->'events',true);
 ELSE
  v_replacement := jsonb_build_object('superseded','[]'::jsonb,'blocked','[]'::jsonb,'decisions','[]'::jsonb);
 END IF;
 IF EXISTS(SELECT FROM jsonb_array_elements(v_replacement->'decisions') d WHERE d->>'action'='supersede') THEN
  v_ctx := sofa.event_context(p_src,v_events);
  v_reconciled := public.fn_sofascore_reconcile(v_input||jsonb_build_object('ctx',v_ctx));
 END IF;
 SELECT coalesce(jsonb_agg(e ORDER BY n),'[]') INTO v_kept
 FROM jsonb_array_elements(v_reconciled->'events') WITH ORDINALITY kept(e,n)
 WHERE NOT v_replacement->'superseded' ? (e->>'external_id');
 UPDATE sofa.observation SET normalized=v_kept WHERE request_id=p_request;
 FOR v_patch IN SELECT value FROM jsonb_array_elements(v_reconciled->'patches') LOOP
  v_event := v_patch->'event';
  IF v_replacement->'superseded' ? (v_event->>'external_id')
    OR v_replacement->'blocked' ? (v_event->>'external_id') THEN CONTINUE; END IF;
  SELECT * INTO v_saved FROM sofa.event WHERE source_id=p_src.id AND external_id=v_event->>'external_id';
  v_kickoff := (v_event->>'kickoff')::timestamptz;
  v_eligible := coalesce(v_saved.details_eligible,false) OR v_event->>'status'='in_progress'
   OR coalesce(v_kickoff>=p_src.detail_after,false)
   OR (coalesce(v_kickoff>=p_src.detail_after-interval '6 hours',false) AND EXISTS(
    SELECT 1 FROM jsonb_array_elements(v_ctx->'games') g WHERE g->>'external_id'=v_event->>'external_id' AND NOT (g->>'played')::boolean));
  IF v_eligible THEN
   INSERT INTO sofa.event(source_id,external_id,snapshot,details_eligible) VALUES(p_src.id,v_event->>'external_id','{}',true)
   ON CONFLICT(source_id,external_id) DO UPDATE SET details_eligible=true WHERE NOT sofa.event.details_eligible;
  END IF;
  v_result := sofa.apply_source_patch(p_src.id,v_patch,jsonb_build_object('request',p_request));
  IF NOT (v_result->>'applied')::boolean OR ((v_event->>'played')::boolean AND NOT (v_result->>'result_ready')::boolean) THEN CONTINUE; END IF;
  IF (v_event->>'terminal')::boolean AND jsonb_array_length(v_patch->'reviews')=0
   AND (v_event->>'status'<>'finished' OR (v_event->>'played')::boolean) THEN v_accepted := v_accepted||(v_event->>'external_id'); END IF;
  v_changed := v_saved.snapshot IS NOT NULL AND v_saved.snapshot<>'{}' AND EXISTS(SELECT 1 FROM unnest(ARRAY['home_score','away_score','home_aet','away_aet','home_pen','away_pen']) k
   WHERE v_saved.snapshot->k IS DISTINCT FROM v_event->k);
  v_queue := v_event->>'status'='finished' AND (v_event->>'played')::boolean AND v_eligible
   AND (jsonb_array_length(v_patch->'rows')>0 OR jsonb_array_length(v_patch->'reviews')=0);
  INSERT INTO sofa.event(source_id,external_id,snapshot,details_eligible) VALUES(p_src.id,v_event->>'external_id',v_event,v_eligible)
  ON CONFLICT(source_id,external_id) DO UPDATE SET snapshot=EXCLUDED.snapshot,details_eligible=sofa.event.details_eligible OR EXCLUDED.details_eligible
  WHERE sofa.event.snapshot IS DISTINCT FROM EXCLUDED.snapshot OR EXCLUDED.details_eligible AND NOT sofa.event.details_eligible;
  IF v_queue THEN
   FOREACH v_detail IN ARRAY ARRAY['lineups','incidents'] LOOP
    v_key := 'event/'||(v_event->>'external_id')||'/'||v_detail;
    v_detail_id := sofa.put_resource(p_src.id,v_detail,v_key,jsonb_build_object('event_id',v_event->>'external_id'),p_now,5);
    -- A corrected final asks its details again from the start.
    IF v_changed THEN PERFORM sofa.tell(v_detail_id,'reopened','{}'); END IF;
   END LOOP;
  END IF;
 END LOOP;
 IF p_res.family='round' THEN
  SELECT coalesce(jsonb_agg(g),'[]') INTO v_pending FROM jsonb_array_elements(sofa.round_games(p_src.id,v_meta->'round')) g
   WHERE NOT (g->>'external_id' = ANY(v_accepted)) OR g->>'external_id' IS NULL;
  v_unresolved := EXISTS(SELECT 1 FROM jsonb_array_elements(v_kept) e
   WHERE NOT (e->>'terminal')::boolean OR (e->>'status'='finished' AND NOT (e->>'played')::boolean)) OR v_pending<>'[]';
 ELSE
  v_unresolved := EXISTS(SELECT 1 FROM jsonb_array_elements(v_kept) e WHERE NOT (e->>'external_id' = ANY(v_accepted)));
 END IF;
 IF p_res.family='round' AND p_src.event_scope<>'fixtures' AND p_body->'hasNextPage'='true'::jsonb THEN
  v_page := coalesce((v_meta->>'page')::integer,0)+1;
  v_key := sofa.round_path(p_src.unique_tournament_id,p_src.season_id,v_meta->'round',v_page);
  PERFORM sofa.put_resource(p_src.id,'round',v_key,jsonb_build_object('round',v_meta->'round','page',v_page),p_now,0);
 END IF;
 IF v_kept<>'[]' AND p_res.family='round' THEN
  v_meta := v_meta||jsonb_build_object('events',(SELECT jsonb_agg(e->'external_id') FROM jsonb_array_elements(v_kept) e));
 END IF;
 RETURN jsonb_build_object('owed',v_kept||v_pending,'kept',v_kept<>'[]','meta',v_meta,'unresolved',v_unresolved,
  'terminal',NOT EXISTS(SELECT 1 FROM jsonb_array_elements(v_kept) e WHERE NOT (e->>'terminal')::boolean));
END $$;

CREATE OR REPLACE FUNCTION sofa.fail(p_resource uuid,p_outcome jsonb) RETURNS void
LANGUAGE plpgsql SET search_path=sofa,public,pg_temp AS $$
DECLARE v_res sofa.resource; v_status integer := coalesce((p_outcome->'data'->>'status')::integer,0);
 v_after text := p_outcome->'data'->'headers'->>'retry-after'; v_retry bigint := 0; v_state jsonb;
BEGIN
 PERFORM 1 FROM sofa.control WHERE id FOR UPDATE;
 PERFORM sofa.charge(p_outcome);
 IF v_after ~ '^[0-9]+$' THEN v_retry := sofa.ms(clock_timestamp())+v_after::bigint*1000;
 ELSIF nullif(v_after,'') IS NOT NULL THEN v_retry := sofa.ms(v_after::timestamptz);
 END IF;
 UPDATE sofa.resource SET last_error=coalesce(p_outcome->'data'->>'error','status '||(p_outcome->'data'->>'status'),p_outcome->'data'->>'reason',p_outcome->>'kind')
 WHERE id=p_resource RETURNING * INTO STRICT v_res;
 v_state := sofa.tell(p_resource,'failed',jsonb_build_object('status',v_status,'retry_at',greatest(v_retry,0)));
 IF sofa.retired_fixture_resource(v_res) THEN
  PERFORM sofa.tell(p_resource,'stopped','{}');
 ELSIF v_state->>'phase'='review' THEN
  PERFORM sofa.review_item(v_res.source_id,'details',v_res.resource_key,'detail HTTP retries exhausted',jsonb_build_object('status',v_status));
 END IF;
 IF v_status IN (401,403,429) THEN
  PERFORM sofa.provider('refused',jsonb_build_object('status',v_status,'until',CASE WHEN v_status=429 THEN (v_state->>'due')::bigint ELSE 0 END));
 END IF;
END $$;
REVOKE ALL ON FUNCTION sofa.fail(uuid,jsonb) FROM PUBLIC;

CREATE OR REPLACE FUNCTION sofa.receive(p_request uuid,p_source uuid,p_family text,p_key text,p_seq bigint,p_outcome jsonb)
RETURNS void LANGUAGE plpgsql SET search_path=sofa,public,pg_temp SET timezone='UTC' AS $$
DECLARE
 v_src sofa.source; v_res sofa.resource; v_body jsonb; v_now timestamptz := clock_timestamp(); v_step jsonb;
 v_ends date; v_state jsonb;
BEGIN
 PERFORM 1 FROM sofa.control WHERE id FOR UPDATE;
 PERFORM sofa.charge(p_outcome);
 INSERT INTO sofa.observation(request_id,source_id,family,resource_key,seq,response)
 VALUES(p_request,p_source,p_family,p_key,p_seq,p_outcome->'data');
 IF EXISTS(SELECT 1 FROM sofa.current WHERE source_id=p_source AND resource_key=p_key AND seq<>p_seq) THEN RETURN; END IF;
 SELECT * INTO STRICT v_src FROM sofa.source WHERE id=p_source;
 SELECT * INTO STRICT v_res FROM sofa.resource WHERE source_id=p_source AND resource_key=p_key FOR UPDATE;
 IF sofa.retired_fixture_resource(v_res) THEN RETURN; END IF;
 v_body := (p_outcome->'data'->>'body')::jsonb;
 IF jsonb_typeof(v_body) IS DISTINCT FROM 'object' OR v_body ? 'error' THEN RAISE EXCEPTION 'invalid source payload'; END IF;
 v_step := CASE
  WHEN p_family='rounds' THEN sofa.receive_rounds(v_src,v_body,v_now)
  WHEN p_family IN ('round','event') THEN sofa.receive_events(v_src,v_res,p_request,v_body,v_now)
  WHEN p_family IN ('lineups','incidents') THEN sofa.receive_details(v_src,v_res,v_body,v_now) END;
 IF v_step IS NULL THEN RAISE EXCEPTION 'unknown resource family'; END IF;
 IF sofa.retired_fixture_resource(v_res) THEN RETURN; END IF;
 SELECT ends INTO v_ends FROM championship WHERE id=v_src.championship_id;
 v_state := sofa.tell(v_res.id,'fetched',jsonb_build_object(
  'owed',sofa.owed(v_step->'owed'),'kept',coalesce((v_step->>'kept')::boolean,false),
  'terminal',coalesce((v_step->>'terminal')::boolean,false),'unresolved',coalesce((v_step->>'unresolved')::boolean,false),
  'fixtures',v_src.event_scope='fixtures','complete',coalesce((v_step->>'complete')::boolean,false),
  'max_age',coalesce((regexp_match(coalesce(p_outcome->'data'->'headers'->>'cache-control',''),'(?:^|,)\s*(?:s-maxage|max-age)=(\d+)'))[1]::integer,-1),
  'ends',coalesce(sofa.ms(v_ends::timestamptz),0)));
 IF v_state->>'phase'='review' THEN
  PERFORM sofa.review_item(v_src.id,'details',v_res.meta->>'event_id','detail retries exhausted',v_state);
 END IF;
 -- After its season a round left owing fixtures is audited weekly; each audit is a review.
 IF p_family IN ('rounds','round') AND v_src.event_scope<>'fixtures' AND v_ends IS NOT NULL
  AND v_now>=v_ends::timestamptz+interval '30 days' AND (v_step->>'unresolved')::boolean THEN
  PERFORM sofa.review_item(v_src.id,p_family,v_res.path,'stale season has unresolved fixtures',jsonb_build_object('resource',v_res.path));
 END IF;
 UPDATE sofa.resource SET meta=coalesce(v_step->'meta',v_res.meta),last_success_at=v_now,last_error=NULL WHERE id=v_res.id;
END $$;
REVOKE ALL ON FUNCTION sofa.receive(uuid,uuid,text,text,bigint,jsonb) FROM PUBLIC;

REVOKE ALL ON sofa.supersession,sofa.fixture_observation FROM PUBLIC;
REVOKE ALL ON FUNCTION sofa.fixture_key(jsonb),sofa.fixture_candidate(jsonb,jsonb),
 sofa.pristine_fixture(uuid,text,uuid),sofa.retired_fixture_resource(sofa.resource),
 sofa.reconcile_fixtures(uuid,jsonb,boolean),sofa.audit_duplicates(uuid,boolean),sofa.event_context(sofa.source,jsonb) FROM PUBLIC;
