-- Migration 179 (16 Dec 2026)
-- A shared search link opens the suggestion list, the same as typing.
-- Audit wording approved with the plan on 16.12.2026.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

INSERT INTO site_audit_entries (entry_key, happened_at, title, description, area, card_keys, term_keys, migration)
VALUES (
  '2026-12-16-search-link-suggestions',
  DATE '2026-12-16',
  'קישור חיפוש פותח את רשימת ההצעות',
  'פתיחת קישור עם מילת חיפוש מציגה את רשימת השירותים והמונחים, כמו אחרי הקלדה בתיבה. כל הכרטיסים מוצגים רק אחרי לחיצה על „הצג את כל הכרטיסים”.',
  'ui',
  '{}',
  '{}',
  '179_search_link_suggestions.sql'
)
ON CONFLICT (entry_key) DO NOTHING;

COMMIT;
