-- Migration 164 (1 Dec 2026)
-- Audit log entry for the search dropdown.
-- Description approved by the site owner on 01.12.2026.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

INSERT INTO site_audit_entries (entry_key, happened_at, title, description, area, card_keys, term_keys, migration)
VALUES (
  '2026-12-01-search-suggestions',
  DATE '2026-12-01',
  'חיפוש שמציע כרטיסים ומונחים',
  'תיבת החיפוש מציגה רשימה של שירותים ומונחים מהמילון שמתאימים לכל מילה שהוקלדה, גם ביחיד וברבים. שירות שמופיע בכמה מקטעים מופיע פעם אחת, ואפשר לפתוח אותו במקטע שנבחר או להציג את כל הכרטיסים המתאימים.',
  'ui',
  '{}',
  '{}',
  '164_search_suggestions.sql'
)
ON CONFLICT (entry_key) DO NOTHING;

COMMIT;
