-- Migration 193 (31 Dec 2026)
-- Monthly search rollup keeps the larger stored count after raw text is purged.
-- Code-guessing limits live in the database, not in each server instance.
-- Sent login codes and reset/confirm links are stripped from email_outbox.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

CREATE OR REPLACE FUNCTION roll_up_search_queries() RETURNS integer AS $$
DECLARE
  affected integer;
BEGIN
  INSERT INTO search_query_monthly (month, search_query, occurrences, sessions)
  SELECT date_trunc('month', occurred_at)::date AS month,
         search_query,
         COUNT(*)::int,
         COUNT(DISTINCT session_id)::int
    FROM events
   WHERE search_query IS NOT NULL
     AND occurred_at < now() - interval '30 days'
   GROUP BY 1, 2
  HAVING COUNT(*) >= 5
  ON CONFLICT (month, search_query) DO UPDATE
    SET occurrences = GREATEST(search_query_monthly.occurrences, EXCLUDED.occurrences),
        sessions    = GREATEST(search_query_monthly.sessions, EXCLUDED.sessions);
  GET DIAGNOSTICS affected = ROW_COUNT;
  RETURN affected;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION roll_up_search_queries() IS
  'Monthly rollup of events.search_query. On conflict, keeps the larger stored count so a later purge of raw text cannot shrink the month.';

CREATE TABLE IF NOT EXISTS auth_rate_limits (
  bucket_key         TEXT        PRIMARY KEY,
  window_started_at  TIMESTAMPTZ NOT NULL,
  hits               INTEGER     NOT NULL
);

COMMENT ON TABLE auth_rate_limits IS
  'Shared attempt counters for login, OTP verify, reset, and the other rateLimit keys. One row per bucket; a new window starts when the old one expires.';

CREATE OR REPLACE FUNCTION purge_old_rate_limits() RETURNS integer AS $$
DECLARE
  affected integer;
BEGIN
  DELETE FROM auth_rate_limits
   WHERE window_started_at < now() - interval '1 day';
  GET DIAGNOSTICS affected = ROW_COUNT;
  RETURN affected;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION purge_old_rate_limits() IS
  'Deletes auth_rate_limits rows whose window started more than a day ago.';

-- Already-sent mail should not keep a live code or token.
UPDATE email_outbox
   SET payload = payload - 'code' - 'confirmUrl' - 'resetUrl' - 'acceptUrl'
 WHERE sent_at IS NOT NULL
   AND (
     payload ? 'code'
     OR payload ? 'confirmUrl'
     OR payload ? 'resetUrl'
     OR payload ? 'acceptUrl'
   );

CREATE OR REPLACE FUNCTION purge_sent_secret_outbox() RETURNS integer AS $$
DECLARE
  affected integer;
BEGIN
  DELETE FROM email_outbox
   WHERE sent_at IS NOT NULL
     AND sent_at < now() - interval '90 days'
     AND kind IN ('confirm', 'reset', 'care_otp', 'care_share_otp', 'care_grant_invite');
  GET DIAGNOSTICS affected = ROW_COUNT;
  RETURN affected;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION purge_sent_secret_outbox() IS
  'Deletes sent confirm, reset, OTP, and grant-invite outbox rows older than 90 days. Weekly rows stay so the digest can see the last send.';

COMMIT;
