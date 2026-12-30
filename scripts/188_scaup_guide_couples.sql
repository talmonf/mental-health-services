-- Migration 188 (30 Dec 2026)
-- Audit log: a new guide on where to find couples therapy.
-- Description approved on 30.12.2026.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

INSERT INTO site_audit_entries (entry_key, happened_at, title, description, area, card_keys, term_keys, migration)
VALUES (
  '2026-12-30-scaup-guide-couples',
  DATE '2026-12-30',
  'מדריכים: טיפול זוגי',
  'במדריך נוסף מאמר על איפה למצוא טיפול זוגי, בעברית ובאנגלית, עם קישור במונח טיפול זוגי ובקטגוריה איתור מטפלים.',
  'glossary',
  '{}',
  ARRAY['couples_therapy'],
  '188_scaup_guide_couples.sql'
)
ON CONFLICT (entry_key) DO NOTHING;

COMMIT;
