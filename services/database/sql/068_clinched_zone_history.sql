SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '60s';

ALTER TABLE public.odds_history_result ADD COLUMN IF NOT EXISTS impossible boolean NOT NULL DEFAULT false;
ALTER TABLE public.team_odds_history ADD COLUMN IF NOT EXISTS impossible boolean NOT NULL DEFAULT false;

-- A zone is clinched, exactly 100, when every position outside it holds 0 and
-- is proved impossible. Otherwise both sides keep their positive mass.
CREATE OR REPLACE FUNCTION public.odds_zone_percent(percentages jsonb, included integer[], impossible integer[])
RETURNS numeric LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE SET search_path=pg_catalog AS $$
  WITH cells AS (
    SELECT key::integer AS pos, value::numeric AS pct, key::integer=ANY(included) AS in_zone
    FROM jsonb_each_text(percentages)
  ), totals AS (
    SELECT coalesce(sum(pct) FILTER (WHERE in_zone),0) AS inside,
      coalesce(sum(pct) FILTER (WHERE NOT in_zone),0) AS outside,
      bool_or(in_zone) AND bool_and(in_zone OR (pct=0 AND pos=ANY(impossible))) AS clinched
    FROM cells
  )
  SELECT CASE WHEN clinched THEN 100
    WHEN outside>0 AND inside>outside THEN least(inside,100-outside)
    ELSE inside END FROM totals
$$;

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
  INSERT INTO team_odds_history AS history(id,group_id,team_id,recorded_on,captured_at,position,percent,source,impossible)
  SELECT id,group_id,team_id,recorded_on,captured_at,position,percent,'computed',impossible FROM odds_history_result
  ON CONFLICT (id) DO UPDATE SET captured_at=EXCLUDED.captured_at,percent=EXCLUDED.percent,
    source=EXCLUDED.source,impossible=EXCLUDED.impossible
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

CREATE OR REPLACE FUNCTION build_team_odds_series(target_group uuid,target_team uuid,first_position integer,last_position integer,sparse_positions text) RETURNS jsonb
LANGUAGE sql STABLE SET search_path=public,pg_temp AS $$
  WITH zone AS (
    SELECT CASE WHEN sparse_positions<>'' THEN competition_zone_positions(sparse_positions)
      ELSE ARRAY(SELECT generate_series(first_position,last_position)) END AS positions,
      (SELECT count(*)::integer FROM team_group WHERE group_id=target_group) AS members
  ), daily AS (
    SELECT h.recorded_on,
      -- A whole computed vector can prove a clinch; a partial day only sums the zone.
      CASE WHEN count(*)=z.members AND min(h.position)=1 AND max(h.position)=z.members
          AND count(DISTINCT h.position)=z.members AND bool_and(h.percent BETWEEN 0 AND 100)
          AND abs(sum(h.percent::numeric)-100)<=0.05 AND count(DISTINCT h.source)=1 THEN
        to_jsonb(odds_zone_percent(jsonb_object_agg(h.position::text,h.percent),z.positions,
          coalesce(array_agg(h.position) FILTER (WHERE h.impossible AND h.percent=0 AND h.source='computed'),'{}'::integer[])))
        WHEN count(*) FILTER (WHERE h.position=ANY(z.positions))=cardinality(z.positions) THEN
          to_jsonb(least(100,greatest(0,sum(h.percent) FILTER (WHERE h.position=ANY(z.positions)))))
      END AS percent
    FROM team_odds_history h CROSS JOIN zone z
    WHERE h.group_id=target_group AND h.team_id=target_team
    GROUP BY h.recorded_on,z.members,z.positions
  ), points AS (
    SELECT recorded_on,jsonb_build_object('x',(extract(epoch FROM (recorded_on::timestamp AT TIME ZONE 'UTC'))*1000)::bigint,
      'y',percent,'label',to_char(recorded_on,'YYYY-MM-DD')) AS point FROM daily WHERE percent IS NOT NULL
  ), picked AS (
    -- The sampler reads y as a double; it only chooses days, so each keeps its decimal.
    SELECT s->>'label' AS day FROM jsonb_array_elements(sample_team_series(
      (SELECT coalesce(jsonb_agg(point ORDER BY recorded_on),'[]'::jsonb) FROM points))) s
  )
  SELECT jsonb_build_object('kind','line','yMin',0,'yMax',100,'series',jsonb_build_array(jsonb_build_object(
    'label','Position reach','points',coalesce(jsonb_agg(point ORDER BY recorded_on),'[]'::jsonb))))
  FROM points JOIN picked ON picked.day=points.point->>'label'
$$;

CREATE OR REPLACE FUNCTION build_team_odds_series(target_group uuid,target_team uuid,first_position integer,last_position integer) RETURNS jsonb
LANGUAGE sql STABLE SET search_path=public,pg_temp AS $$
  SELECT build_team_odds_series(target_group,target_team,first_position,last_position,'')
$$;

CREATE OR REPLACE FUNCTION build_team_odds_progress(target_group uuid,target_team uuid) RETURNS jsonb
LANGUAGE sql STABLE SET search_path=public,pg_temp AS $$
  WITH members AS (
    SELECT count(*)::integer AS n FROM team_group WHERE group_id=target_group
  ), zones AS (
    SELECT z.id,z.name,z.color,z.first,z.last,
      CASE WHEN z.positions<>'' THEN competition_zone_positions(z.positions)
        ELSE ARRAY(SELECT generate_series(z.first,z.last)) END AS positions
    FROM zone z WHERE z.group_id=target_group
  ), daily AS (
    SELECT h.recorded_on,max(h.captured_at) AS captured_at,min(h.source) AS source,
      jsonb_object_agg(h.position::text,h.percent ORDER BY h.position) AS percentages,
      coalesce(array_agg(h.position) FILTER (WHERE h.impossible AND h.percent=0 AND h.source='computed'),'{}'::integer[]) AS impossible,
      count(*)=m.n AND min(h.position)=1 AND max(h.position)=m.n
        AND count(DISTINCT h.position)=m.n
        AND bool_and(h.percent BETWEEN 0 AND 100)
        AND abs(sum(h.percent::numeric)-100)<=0.05
        AND count(DISTINCT h.source)=1 AS complete
    FROM team_odds_history h CROSS JOIN members m
    WHERE h.group_id=target_group AND h.team_id=target_team
    GROUP BY h.recorded_on,m.n
  ), ordered AS (
    SELECT *,row_number() OVER(ORDER BY recorded_on) AS rn,count(*) OVER() AS total
    FROM daily WHERE complete
  ), picked AS (
    -- At most 360 whole snapshots, both endpoints kept, so every position and
    -- hover value of a retained day stays aligned.
    SELECT o.* FROM ordered o WHERE total<=360 OR rn IN (
      SELECT 1+floor(k::numeric*(o.total-1)/359)::bigint FROM generate_series(0,359) k
    )
  ), snapshots AS (
    SELECT d.recorded_on,jsonb_build_object('day',d.recorded_on::text,
      'source',d.source,'percentages',d.percentages,'lastGame',g.value,
      'zoneValues',coalesce((SELECT jsonb_object_agg(z.id::text,
        odds_zone_percent(d.percentages,z.positions,d.impossible))
        FROM zones z),'{}'::jsonb)) AS value
    FROM picked d CROSS JOIN members m
    LEFT JOIN LATERAL (
      SELECT jsonb_build_object('slug',g.slug,'homeName',h.name,'awayName',a.name,
        'homeScore',g.home_score,'awayScore',g.away_score) AS value
      FROM stage_group sg JOIN game g ON g.phase_id=sg.phase_id
        JOIN team h ON h.id=g.home_id JOIN team a ON a.id=g.away_id
      WHERE sg.id=target_group AND g.played AND g.home_score IS NOT NULL AND g.away_score IS NOT NULL
        AND (g.home_id=target_team OR g.away_id=target_team)
        -- A replay published on a later day still closes on its recorded UTC day.
        AND CASE WHEN d.captured_at IS NULL
          OR d.captured_at>=((d.recorded_on+1)::timestamp AT TIME ZONE 'UTC') THEN
          CASE WHEN g.kickoff IS NULL THEN g.day<=d.recorded_on
            ELSE g.kickoff < ((d.recorded_on+1)::timestamp AT TIME ZONE 'UTC') END
          ELSE CASE WHEN g.kickoff IS NULL THEN
            CASE WHEN d.source='computed' THEN g.day<=d.recorded_on
              ELSE g.day < (d.captured_at AT TIME ZONE 'UTC')::date END
            ELSE g.kickoff<=d.captured_at END END
      ORDER BY coalesce((g.kickoff AT TIME ZONE 'UTC')::date,g.day) DESC,g.kickoff DESC NULLS LAST,g.id DESC LIMIT 1
    ) g ON true
  )
  SELECT jsonb_build_object('version',1,'kind','odds-progress','positionCount',m.n,
    'sourceCount',(SELECT count(*) FROM daily),
    'retainedCount',(SELECT count(*) FROM picked),
    'omittedCount',(SELECT count(*) FROM daily WHERE NOT complete),
    'zones',coalesce((SELECT jsonb_agg(jsonb_build_object('id',id,'name',name,'color',color,
      'first',first,'last',last) ORDER BY first,last,id) FROM zones),'[]'::jsonb),
    'positions',coalesce((SELECT jsonb_agg(jsonb_build_object('position',p,
      'color',(SELECT color FROM zones WHERE p=ANY(positions) ORDER BY first,last,id LIMIT 1),
      'zoneIds',coalesce((SELECT jsonb_agg(id ORDER BY first,last,id) FROM zones WHERE p=ANY(positions)),'[]'::jsonb))
      ORDER BY p DESC) FROM generate_series(1,m.n) p),'[]'::jsonb),
    'snapshots',coalesce((SELECT jsonb_agg(value ORDER BY recorded_on) FROM snapshots),'[]'::jsonb))
  FROM members m
$$;
