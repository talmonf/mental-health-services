-- Migration 197 (1 Jan 2027)
-- Keeps search wording after 90 days, cut off from the visitor who typed it.
--
-- RUN ONLY AFTER the new /privacy text is live. Searches made from the moment this
-- script runs are covered; earlier ones are deleted at 90 days, as was promised then.
--
-- When a search reaches 90 days, purge_old_search_queries() first adds it to
-- search_history, then clears it from events, in one transaction. It is added only if
--   * at least two different visitors made it, or
--   * an admin approved it in /admin#searches, or
--   * the same words are already in search_history.
-- Anything else is deleted. Searches by admins are not counted or kept.
--
-- What is left out on purpose: visitor, session, account, country, device, date.
-- Listing clicks are totalled with no month at all: on a small site "March, this listing"
-- would point to one visit in events. For the same reason results_count is cleared from
-- the original event along with the words.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

CREATE TABLE IF NOT EXISTS search_history_settings (
  only_row   BOOLEAN     PRIMARY KEY DEFAULT true CHECK (only_row),
  starts_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);
INSERT INTO search_history_settings DEFAULT VALUES ON CONFLICT DO NOTHING;
COMMENT ON TABLE search_history_settings IS
  'starts_at: searches made before this are never added to search_history.';

CREATE TABLE IF NOT EXISTS search_history (
  month            DATE    NOT NULL,
  search_query     TEXT    NOT NULL,
  visits           INTEGER NOT NULL,
  visits_no_result INTEGER NOT NULL,
  PRIMARY KEY (month, search_query)
);
COMMENT ON TABLE search_history IS
  'Searches kept after 90 days with no visitor, session, account, country, device or date. One visit counts once per search.';

CREATE TABLE IF NOT EXISTS search_history_clicks (
  search_query TEXT    NOT NULL,
  entry_id     TEXT    NOT NULL,
  visits       INTEGER NOT NULL,
  PRIMARY KEY (search_query, entry_id)
);
COMMENT ON TABLE search_history_clicks IS
  'Listings opened after a kept search, as all-time totals. No month, so a row cannot be matched to one visit.';

CREATE TABLE IF NOT EXISTS search_history_approved (
  search_query TEXT PRIMARY KEY
);
COMMENT ON TABLE search_history_approved IS
  'Searches an admin checked and found to identify no one. Deleted searches are not listed anywhere.';

CREATE OR REPLACE FUNCTION normalize_search_query(raw text) RETURNS text AS $$
  SELECT nullif(lower(btrim(regexp_replace(raw, '\s+', ' ', 'g'))), '');
$$ LANGUAGE sql IMMUTABLE;

-- One row per typed search still holding its words. Link opens and glossary keys are not typed
-- searches. A visitor who was ever signed in counts as that account, on every device.
CREATE OR REPLACE VIEW search_history_candidates AS
WITH known AS (
  SELECT user_pseudo_id::text AS pseudo_id, max(user_id::text) AS user_id
    FROM sessions
   WHERE user_pseudo_id IS NOT NULL AND user_id IS NOT NULL
   GROUP BY 1
), typed AS (
  SELECT e.occurred_at,
         e.session_id,
         normalize_search_query(e.search_query) AS search_query,
         e.results_count,
         coalesce(e.user_id::text, k.user_id) AS account_id,
         coalesce(e.user_id::text, k.user_id, nullif(e.extra->>'user_pseudo_id', ''), e.session_id::text) AS visitor
    FROM events e
    LEFT JOIN known k ON k.pseudo_id = e.extra->>'user_pseudo_id'
   WHERE e.event_type = 'search'
     AND e.search_query IS NOT NULL
     AND e.occurred_at >= (SELECT starts_at FROM search_history_settings)
)
SELECT t.occurred_at, t.session_id, t.search_query, t.results_count, t.visitor
  FROM typed t
 WHERE t.search_query IS NOT NULL
   AND t.search_query NOT LIKE '%[redacted\_%'
   AND NOT EXISTS (SELECT 1 FROM users u WHERE u.id::text = t.account_id AND u.is_admin);

CREATE OR REPLACE FUNCTION archive_old_searches(cutoff timestamptz) RETURNS integer AS $$
DECLARE
  affected integer;
BEGIN
  CREATE TEMP TABLE _search_archive ON COMMIT DROP AS
  WITH keep AS (
    SELECT search_query
      FROM search_history_candidates
     GROUP BY 1
    HAVING count(DISTINCT visitor) >= 2
     UNION
    SELECT search_query FROM search_history_approved
     UNION
    SELECT search_query FROM search_history
  )
  SELECT c.*
    FROM search_history_candidates c
    JOIN keep USING (search_query)
   WHERE c.occurred_at < cutoff;

  INSERT INTO search_history AS h (month, search_query, visits, visits_no_result)
  SELECT month, search_query, count(*)::int, (count(*) FILTER (WHERE no_result))::int
    FROM (
      SELECT date_trunc('month', min(occurred_at) AT TIME ZONE 'Asia/Jerusalem')::date AS month,
             search_query,
             coalesce(max(results_count) = 0, false) AS no_result
        FROM _search_archive
       GROUP BY session_id, search_query
    ) v
   GROUP BY 1, 2
  ON CONFLICT (month, search_query) DO UPDATE
    SET visits = h.visits + EXCLUDED.visits,
        visits_no_result = h.visits_no_result + EXCLUDED.visits_no_result;
  GET DIAGNOSTICS affected = ROW_COUNT;

  -- A listing counts when it was clicked within 30 minutes of the search, in the same visit,
  -- and no different search was made in between.
  INSERT INTO search_history_clicks AS h (search_query, entry_id, visits)
  SELECT s.search_query, k.entry_id, count(DISTINCT s.session_id)::int
    FROM _search_archive s
    JOIN events k
      ON k.session_id = s.session_id
     AND k.event_type = 'click'
     AND k.entry_id IS NOT NULL
     AND k.occurred_at >= s.occurred_at
     AND k.occurred_at < s.occurred_at + interval '30 minutes'
   WHERE NOT EXISTS (
     SELECT 1 FROM events o
      WHERE o.session_id = s.session_id
        AND o.event_type = 'search'
        AND o.occurred_at > s.occurred_at
        AND o.occurred_at <= k.occurred_at
        AND normalize_search_query(o.search_query) IS DISTINCT FROM s.search_query
   )
   GROUP BY 1, 2
  ON CONFLICT (search_query, entry_id) DO UPDATE SET visits = h.visits + EXCLUDED.visits;

  DROP TABLE _search_archive;
  RETURN affected;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION purge_old_search_queries() RETURNS integer AS $$
DECLARE
  affected integer;
  cutoff timestamptz := now() - interval '90 days';
BEGIN
  PERFORM archive_old_searches(cutoff);

  -- Nulled, not deleted: the event still counts as a search for volume reporting.
  -- Query strings on stored URLs, and the label of a shared search link, are the same text.
  UPDATE events
     SET search_query = NULL,
         results_count = NULL,
         element_text_short = CASE
           WHEN event_type IN ('search_link_copied', 'search_link_opened')
             OR element_type IN ('search_link_copied', 'search_link_opened') THEN NULL
           ELSE element_text_short
         END,
         page_url = strip_url_query(page_url),
         server_referrer = strip_url_query(server_referrer),
         extra = CASE
           WHEN extra->>'entry_url' IS NOT NULL THEN jsonb_set(extra, '{entry_url}', to_jsonb(strip_url_query(extra->>'entry_url')), true)
           ELSE extra
         END
   WHERE occurred_at < cutoff
     AND (
       search_query IS NOT NULL
       OR (element_text_short IS NOT NULL AND (
             event_type IN ('search_link_copied', 'search_link_opened')
             OR element_type IN ('search_link_copied', 'search_link_opened')))
       OR (page_url IS NOT NULL AND position('?' in page_url) > 0)
       OR (server_referrer IS NOT NULL AND position('?' in server_referrer) > 0)
       OR (extra->>'entry_url' IS NOT NULL AND position('?' in extra->>'entry_url') > 0)
     );
  GET DIAGNOSTICS affected = ROW_COUNT;
  RETURN affected;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION purge_old_search_queries() IS
  'At 90 days: copies qualifying searches to search_history without visitor details, then clears search words from events. Run roll_up_search_queries() first.';

-- Clears shared-search labels that already outlived the 90 days.
SELECT purge_old_search_queries();

INSERT INTO site_audit_entries (entry_key, happened_at, title, description, area, card_keys, term_keys, migration)
VALUES (
  '2027-01-01-search-history',
  DATE '2027-01-01',
  'היסטוריית חיפושים',
  'חיפושים נשמרים אחרי 90 יום בלי פרטי המבקר. חיפוש של מבקר אחד נשמר רק באישור מנהל. מדיניות הפרטיות עודכנה.',
  'admin',
  '{}',
  '{}',
  '197_search_history.sql'
)
ON CONFLICT (entry_key) DO NOTHING;

COMMIT;
