-- Update visit_stats() to return both:
--   - avg_per_month: average unique visitors per completed month, from 2026-10 up to last month (current month excluded)
--   - current_month: unique visitors for the current month only
--
--   py tools/sbdb/sbdb.py exec --env dev  --file sql/20261219_visit_stats.sql
--   py tools/sbdb/sbdb.py exec --env prod --file sql/20261219_visit_stats.sql

BEGIN;

DROP FUNCTION IF EXISTS public.visit_stats();

CREATE FUNCTION public.visit_stats()
RETURNS jsonb
LANGUAGE sql
STABLE
SET search_path TO ''
AS $$
  WITH bounds AS (
    SELECT to_char(now() AT TIME ZONE 'Europe/Paris', 'YYYY-MM') AS current_period
  )
  SELECT jsonb_build_object(
    'avg_per_month', (
      SELECT round(count(*)::numeric / nullif(count(distinct period), 0))
      FROM public.visits, bounds
      WHERE period >= '2026-10'
        AND period < bounds.current_period
    ),
    'current_month', (
      SELECT count(*)
      FROM public.visits, bounds
      WHERE period = bounds.current_period
    )
  );
$$;

GRANT EXECUTE ON FUNCTION public.visit_stats() TO authenticated;

COMMIT;
