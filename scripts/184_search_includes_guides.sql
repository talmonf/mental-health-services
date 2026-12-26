-- Migration 184 (26 Dec 2026)
-- Audit log: directory search now returns guide articles.
-- Description approved on 26.12.2026.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

INSERT INTO site_audit_entries (entry_key, happened_at, title, description, area, card_keys, term_keys, migration)
VALUES (
  '2026-12-26-search-includes-guides',
  DATE '2026-12-26',
  'החיפוש כולל מדריכים',
  'בחיפוש באתר מופיעים עכשיו גם המדריכים. החיפוש מוצא מדריך לפי הכותרת ולפי הטקסט שלו, והשורה פותחת את המדריך.',
  'ui',
  '{}',
  '{}',
  '184_search_includes_guides.sql'
)
ON CONFLICT (entry_key) DO NOTHING;

COMMIT;
