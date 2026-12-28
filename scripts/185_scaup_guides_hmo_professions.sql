-- Migration 185 (28 Dec 2026)
-- Audit log: two new guides, on health-fund versus private treatment, and on psychiatrist, psychologist, and social worker.
-- Description approved on 28.12.2026.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

INSERT INTO site_audit_entries (entry_key, happened_at, title, description, area, card_keys, term_keys, migration)
VALUES (
  '2026-12-28-scaup-guides-hmo-professions',
  DATE '2026-12-28',
  'מדריכים: קופה או פרטי, ומי איש המקצוע',
  'במדריך נוספו שני מאמרים. האחד על הבחירה בין טיפול דרך קופת החולים לטיפול פרטי, עם קישור במונח קופת חולים ובקטגוריות קופות חולים ואיתור מטפלים. השני על ההבדל בין פסיכיאטר, פסיכולוג ועובד סוציאלי, ולמי פונים קודם, עם קישור במונחים פסיכיאטר, פסיכולוג קליני, עובד סוציאלי פסיכיאטרי ורופא משפחה, ובקטגוריה איתור מטפלים.',
  'glossary',
  '{}',
  ARRAY['hmo', 'psychiatrist', 'psychologist', 'social_worker', 'family_doctor'],
  '185_scaup_guides_hmo_professions.sql'
)
ON CONFLICT (entry_key) DO NOTHING;

COMMIT;
