SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '60s';

ALTER TABLE public.zone_chance ADD COLUMN IF NOT EXISTS outside_percent double precision NOT NULL DEFAULT 0;

DO $$ BEGIN
  IF NOT EXISTS (SELECT FROM pg_constraint WHERE conrelid='public.zone_chance'::regclass AND conname='zone_chance_outside_percent_check') THEN
    ALTER TABLE public.zone_chance ADD CONSTRAINT zone_chance_outside_percent_check
      CHECK (outside_percent BETWEEN 0 AND 100) NOT VALID;
  END IF;
  ALTER TABLE public.zone_chance VALIDATE CONSTRAINT zone_chance_outside_percent_check;
END $$;

NOTIFY pgrst,'reload schema';
