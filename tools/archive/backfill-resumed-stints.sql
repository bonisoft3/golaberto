-- Resumed matches in the archive: each appearance's first interval ends at the
-- suspension, and a player who returned gets a second interval. Run once
-- against an imported archive, stopping at the first error so a rejected
-- backfill exits non-zero:
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f backfill-resumed-stints.sql
BEGIN;
SET LOCAL lock_timeout = '15s';
SET LOCAL statement_timeout = '90s';
SELECT public.take_team_projection_turn();

CREATE TEMP TABLE resume_patch(game_id uuid PRIMARY KEY, slug text NOT NULL, minute int NOT NULL) ON COMMIT DROP;
CREATE TEMP TABLE appearance_patch(
    id uuid PRIMARY KEY, game_id uuid NOT NULL, player_id uuid NOT NULL,
    old_on int NOT NULL, old_off int, old_bench boolean NOT NULL,
    new_on int NOT NULL, new_off int NOT NULL
) ON COMMIT DROP;
CREATE TEMP TABLE stint_patch(
    player_game_id uuid NOT NULL, on_minute int NOT NULL, off_minute int NOT NULL,
    PRIMARY KEY (player_game_id, on_minute)
) ON COMMIT DROP;

INSERT INTO resume_patch (game_id, slug, minute) VALUES
    ('a0900000-0000-4000-8000-000000054f23', '2025-02-06-fiorentina-internazionale', 16),
    ('a0900000-0000-4000-8000-000000051faa', '2024-04-25-udinese-roma', 72),
    ('a0900000-0000-4000-8000-00000005358f', '2023-06-17-river-plate-defensa-y-justicia', 25),
    ('a0900000-0000-4000-8000-000000052742', '2023-11-08-samsunspor-istanbulspor', 12),
    ('a0900000-0000-4000-8000-000000053c25', '2024-04-12-estudiantes-boca-juniors', 26),
    ('a0900000-0000-4000-8000-0000000546fb', '2024-10-12-godoy-cruz-san-lorenzo', 47);
INSERT INTO appearance_patch (id, game_id, player_id, old_on, old_off, old_bench, new_on, new_off) VALUES
    ('a0d00000-0000-4000-8000-000000c4e6b7', 'a0900000-0000-4000-8000-000000054f23', 'a0b00000-0000-4000-8000-000000002b3a', 69, 90, false, 0, 16),
    ('a0d00000-0000-4000-8000-000000c4e6b1', 'a0900000-0000-4000-8000-000000054f23', 'a0b00000-0000-4000-8000-000000002b97', 69, 90, false, 0, 16),
    ('a0d00000-0000-4000-8000-000000c4e6a9', 'a0900000-0000-4000-8000-000000054f23', 'a0b00000-0000-4000-8000-000000002b51', 90, 90, false, 0, 16),
    ('a0d00000-0000-4000-8000-000000c4e6ab', 'a0900000-0000-4000-8000-000000054f23', 'a0b00000-0000-4000-8000-0000000015e2', 88, 90, false, 0, 16),
    ('a0d00000-0000-4000-8000-000000ac437d', 'a0900000-0000-4000-8000-000000051faa', 'a0b00000-0000-4000-8000-0000000010c4', 88, 90, false, 0, 72),
    ('a0d00000-0000-4000-8000-000000ac43a2', 'a0900000-0000-4000-8000-000000051faa', 'a0b00000-0000-4000-8000-00000000120d', 0, NULL, true, 72, 88),
    ('a0d00000-0000-4000-8000-000000ac4380', 'a0900000-0000-4000-8000-000000051faa', 'a0b00000-0000-4000-8000-00000000f673', 0, 90, false, 0, 53),
    ('a0d00000-0000-4000-8000-000000ac4398', 'a0900000-0000-4000-8000-000000051faa', 'a0b00000-0000-4000-8000-0000000065d7', 72, 90, false, 53, 90),
    ('a0d00000-0000-4000-8000-0000009bb4ed', 'a0900000-0000-4000-8000-00000005358f', 'a0b00000-0000-4000-8000-00000000635e', 59, 90, false, 0, 25),
    ('a0d00000-0000-4000-8000-0000009bb4ee', 'a0900000-0000-4000-8000-00000005358f', 'a0b00000-0000-4000-8000-00000000ed9b', 66, 90, false, 0, 25),
    ('a0d00000-0000-4000-8000-0000009eb96f', 'a0900000-0000-4000-8000-000000052742', 'a0b00000-0000-4000-8000-0000000025d5', 57, 90, false, 0, 12),
    ('a0d00000-0000-4000-8000-0000009eb97a', 'a0900000-0000-4000-8000-000000052742', 'a0b00000-0000-4000-8000-000000009100', 74, 90, false, 0, 12),
    ('a0d00000-0000-4000-8000-0000009eb97f', 'a0900000-0000-4000-8000-000000052742', 'a0b00000-0000-4000-8000-00000000f1ae', 78, 90, false, 0, 12),
    ('a0d00000-0000-4000-8000-000000aa00ca', 'a0900000-0000-4000-8000-000000053c25', 'a0b00000-0000-4000-8000-000000009ebd', 56, 90, false, 0, 26),
    ('a0d00000-0000-4000-8000-000000bc331c', 'a0900000-0000-4000-8000-0000000546fb', 'a0b00000-0000-4000-8000-000000006b67', 82, 90, false, 0, 47),
    ('a0d00000-0000-4000-8000-000000bc3329', 'a0900000-0000-4000-8000-0000000546fb', 'a0b00000-0000-4000-8000-000000007c05', 88, 90, false, 0, 47),
    ('a0d00000-0000-4000-8000-000000bc332a', 'a0900000-0000-4000-8000-0000000546fb', 'a0b00000-0000-4000-8000-00000000ed8b', 88, 90, false, 0, 47);
INSERT INTO stint_patch (player_game_id, on_minute, off_minute) VALUES
    ('a0d00000-0000-4000-8000-000000c4e6b7', 69, 90),
    ('a0d00000-0000-4000-8000-000000c4e6b1', 69, 90),
    ('a0d00000-0000-4000-8000-000000c4e6ab', 88, 90),
    ('a0d00000-0000-4000-8000-000000ac437d', 88, 90),
    ('a0d00000-0000-4000-8000-0000009bb4ed', 59, 90),
    ('a0d00000-0000-4000-8000-0000009bb4ee', 66, 90),
    ('a0d00000-0000-4000-8000-0000009eb96f', 57, 90),
    ('a0d00000-0000-4000-8000-0000009eb97a', 74, 90),
    ('a0d00000-0000-4000-8000-0000009eb97f', 78, 90),
    ('a0d00000-0000-4000-8000-000000aa00ca', 56, 90),
    ('a0d00000-0000-4000-8000-000000bc331c', 82, 90),
    ('a0d00000-0000-4000-8000-000000bc3329', 88, 90),
    ('a0d00000-0000-4000-8000-000000bc332a', 88, 90);

DO $guard$
BEGIN
  IF EXISTS (
    SELECT FROM resume_patch r LEFT JOIN public.game g ON g.id = r.game_id
    WHERE g.slug IS DISTINCT FROM r.slug OR g.played IS DISTINCT FROM true
  ) THEN RAISE EXCEPTION 'Unexpected fixture in resumption patch'; END IF;

  IF EXISTS (
    SELECT FROM appearance_patch p LEFT JOIN public.player_game a ON a.id = p.id
    WHERE a.game_id IS DISTINCT FROM p.game_id OR a.player_id IS DISTINCT FROM p.player_id
       OR ((a.on_minute, a.off_minute, a.bench) IS DISTINCT FROM (p.old_on, p.old_off, p.old_bench)
           AND (a.on_minute, a.off_minute, a.bench) IS DISTINCT FROM (p.new_on, p.new_off, false))
  ) THEN RAISE EXCEPTION 'Appearance records changed after backfill verification'; END IF;

  IF EXISTS (
    SELECT FROM public.player_game a JOIN stint_patch p ON p.player_game_id = a.id
    WHERE a.additional_on IS NOT NULL
      AND (a.additional_on, a.additional_off) IS DISTINCT FROM (p.on_minute, p.off_minute)
  ) THEN RAISE EXCEPTION 'Existing second interval conflicts with verified backfill'; END IF;
END
$guard$;

UPDATE public.player_game a
SET on_minute = p.new_on, off_minute = p.new_off, bench = false
FROM appearance_patch p WHERE a.id = p.id
  AND (a.on_minute, a.off_minute, a.bench) IS DISTINCT FROM (p.new_on, p.new_off, false);

UPDATE public.player_game a
SET additional_on = p.on_minute, additional_off = p.off_minute
FROM stint_patch p WHERE a.id = p.player_game_id
  AND (a.additional_on, a.additional_off) IS DISTINCT FROM (p.on_minute, p.off_minute);

DO $verify$
BEGIN
  IF EXISTS (
    SELECT FROM public.player_game a JOIN appearance_patch p ON p.id = a.id
    WHERE a.additional_on IS NOT NULL AND NOT EXISTS (
      SELECT FROM stint_patch s WHERE (s.player_game_id, s.on_minute, s.off_minute) = (a.id, a.additional_on, a.additional_off)
    )
  ) THEN RAISE EXCEPTION 'Stored second intervals differ from verified backfill'; END IF;

  IF EXISTS (
    WITH intervals AS (
      SELECT a.game_id, a.side, s.on_minute, s.off_minute
      FROM public.player_game a JOIN resume_patch p USING (game_id)
      CROSS JOIN LATERAL (
        SELECT a.additional_on AS on_minute, a.additional_off AS off_minute WHERE a.additional_on IS NOT NULL
        UNION ALL
        SELECT a.on_minute, a.off_minute
      ) s
      WHERE NOT a.bench AND s.off_minute > s.on_minute
    ), samples AS (
      SELECT r.slug, sides.side, clock.minute, count(i.game_id) AS players
      FROM resume_patch r
      CROSS JOIN (VALUES ('home'), ('away')) sides(side)
      CROSS JOIN generate_series(0, 89) clock(minute)
      LEFT JOIN intervals i ON i.game_id = r.game_id AND i.side = sides.side
        AND clock.minute >= i.on_minute AND clock.minute < i.off_minute
      GROUP BY r.slug, sides.side, clock.minute
    )
    SELECT FROM samples
    WHERE players <> CASE WHEN slug = '2024-04-12-estudiantes-boca-juniors'
                               AND side = 'away' AND minute >= 81 THEN 10 ELSE 11 END
  ) THEN RAISE EXCEPTION 'Backfill intervals do not reproduce verified team sizes'; END IF;
END
$verify$;

COMMIT;
