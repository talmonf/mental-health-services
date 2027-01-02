-- Migration 198 (2 Jan 2027)
-- Audit log: a new guide on what to do when a family member refuses mental-health treatment.
-- Description approved on 02.01.2027.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

INSERT INTO site_audit_entries (entry_key, happened_at, title, description, area, card_keys, term_keys, migration)
VALUES (
  '2027-01-02-scaup-guide-family-refuses',
  DATE '2027-01-02',
  'מדריכים: בן משפחה מסרב לטיפול',
  'במדריך נוסף מאמר על מה אפשר לעשות כשבן משפחה מסרב לטיפול נפשי, בעברית ובאנגלית, עם קישור במונחים תמיכה במשפחות, אשפוז כפוי וצו פסיכיאטרי, ובקטגוריה תמיכה למשפחות.',
  'glossary',
  '{}',
  ARRAY['family_support', 'involuntary_hosp', 'psychiatric_order'],
  '198_scaup_guide_family_refuses.sql'
)
ON CONFLICT (entry_key) DO NOTHING;

COMMIT;
