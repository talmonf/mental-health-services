-- Migration 186 (29 Dec 2026)
-- Audit log: a new guide on getting help from the Rehabilitation Department for a mental injury.
-- Description approved on 29.12.2026.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

INSERT INTO site_audit_entries (entry_key, happened_at, title, description, area, card_keys, term_keys, migration)
VALUES (
  '2026-12-29-scaup-guide-mod-rehab',
  DATE '2026-12-29',
  'מדריכים: שיקום משרד הביטחון',
  'במדריך נוסף מאמר על קבלת סיוע מאגף השיקום במשרד הביטחון בגלל פגיעה נפשית, בעברית ובאנגלית, עם קישור במונחים אגף השיקום במשרד הביטחון ורפורמת נפש אחת, ובקטגוריה משרד הבטחון.',
  'glossary',
  '{}',
  ARRAY['mod_rehab', 'one_soul'],
  '186_scaup_guide_mod_rehab.sql'
)
ON CONFLICT (entry_key) DO NOTHING;

COMMIT;
