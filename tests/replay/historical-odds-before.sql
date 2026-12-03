DO $$ BEGIN
  IF to_regclass('public.odds_history_input') IS NOT NULL
    OR to_regclass('public.odds_history_result') IS NOT NULL
    OR to_regclass('public.rating_request') IS NOT NULL
    OR to_regclass('public.rating_publication') IS NOT NULL
    OR to_regclass('sofa.supersession') IS NOT NULL
    OR to_regprocedure('public.complete_odds_history()') IS NOT NULL THEN
    RAISE EXCEPTION 'historical odds and fixture deduplication must arrive after the carried ledger';
  END IF;
END $$;

INSERT INTO team_odds_history (id, group_id, team_id, recorded_on, position, percent, source)
VALUES (
  '04000000-0000-4000-8000-000000000001:07000000-0000-4000-8000-000000000001:2026-02-01:1',
  '04000000-0000-4000-8000-000000000001',
  '07000000-0000-4000-8000-000000000001',
  '2026-02-01', 1, 35, 'imported'
), (
  '04000000-0000-4000-8000-000000000001:07000000-0000-4000-8000-000000000001:2026-01-01:1',
  '04000000-0000-4000-8000-000000000001',
  '07000000-0000-4000-8000-000000000001',
  '2026-01-01', 1, 40, 'computed'
);
