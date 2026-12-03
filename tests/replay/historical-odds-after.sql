SELECT to_regclass('public.odds_history_input') IS NOT NULL
  AND to_regclass('public.odds_history_result') IS NOT NULL
  AND to_regclass('public.rating_request') IS NOT NULL
  AND to_regclass('public.rating_publication') IS NOT NULL
  AND to_regclass('sofa.supersession') IS NOT NULL
  AND to_regprocedure('public.complete_odds_history()') IS NOT NULL
  AND EXISTS (
    SELECT FROM team_odds_history
    WHERE id = '04000000-0000-4000-8000-000000000001:07000000-0000-4000-8000-000000000001:2026-02-01:1'
      AND percent = 35 AND source = 'imported'
  )
  AND EXISTS (
    SELECT FROM team_odds_history
    WHERE id = '04000000-0000-4000-8000-000000000001:07000000-0000-4000-8000-000000000001:2026-01-01:1'
      AND percent = 40 AND source = 'computed'
  );
