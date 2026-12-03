SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '60s';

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
        (SELECT coalesce(sum((d.percentages->>p::text)::numeric),0)
          FROM unnest(z.positions) p WHERE p BETWEEN 1 AND m.n))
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
