-- Migration 192 (31 Dec 2026)
-- Admin is granted only after the email is verified.
-- Search text in stored URLs is stripped, and leftover copies older than 90 days are cleared.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

UPDATE users
   SET is_admin = false,
       updated_at = now()
 WHERE is_admin
   AND email_verified_at IS NULL;

CREATE OR REPLACE FUNCTION strip_url_query(raw text) RETURNS text AS $$
BEGIN
  IF raw IS NULL OR raw = '' THEN
    RETURN raw;
  END IF;
  RETURN regexp_replace(raw, '\?[^#]*', '');
END;
$$ LANGUAGE plpgsql IMMUTABLE;

CREATE OR REPLACE FUNCTION purge_old_search_queries() RETURNS integer AS $$
DECLARE
  affected integer;
BEGIN
  -- Nulled, not deleted: the event still counts as a search for volume reporting.
  -- Query strings on stored URLs are the same search text, so they go at 90 days too.
  UPDATE events
     SET search_query = NULL,
         page_url = strip_url_query(page_url),
         server_referrer = strip_url_query(server_referrer),
         extra = CASE
           WHEN extra ? 'entry_url' THEN jsonb_set(extra, '{entry_url}', to_jsonb(strip_url_query(extra->>'entry_url')), true)
           ELSE extra
         END
   WHERE occurred_at < now() - interval '90 days'
     AND (
       search_query IS NOT NULL
       OR (page_url IS NOT NULL AND position('?' in page_url) > 0)
       OR (server_referrer IS NOT NULL AND position('?' in server_referrer) > 0)
       OR (extra->>'entry_url' IS NOT NULL AND position('?' in extra->>'entry_url') > 0)
     );
  GET DIAGNOSTICS affected = ROW_COUNT;
  RETURN affected;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION purge_old_search_queries() IS
  'Nulls events.search_query older than 90 days and strips query strings from stored URLs on those rows. Run roll_up_search_queries() first.';

-- Clear copies that already outlived the 90-day promise.
SELECT purge_old_search_queries();

COMMIT;
