-- Migration 172 (13 Dec 2026)
-- Audit log: glossary wording for hospitalization, voluntary and involuntary
-- hospitalization, and the C-PTSD spelling.
-- Description approved by the site owner on 13.12.2026.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

INSERT INTO site_audit_entries (entry_key, happened_at, title, description, area, card_keys, term_keys, migration)
VALUES (
  '2026-12-13-glossary-hospitalization',
  DATE '2026-12-13',
  'עדכון מונחי אשפוז במילון',
  'במילון, המונח אשפוז פסיכיאטרי מתאר עכשיו את האשפוז בקצרה, עם קישורים לאשפוז רצוני ולאשפוז כפוי. באשפוז רצוני נכתב שמי שביקש להשתחרר ישוחרר תוך 48 שעות, אלא אם הפסיכיאטר המחוזי הורה על אשפוז בכפייה, עם קישורים לכל-זכות ולחוק טיפול בחולי נפש. באשפוז כפוי תוקנו התנאים של בדיקה כפויה דחופה, עם קישור לחוק. בפוסט טראומה מורכבת תוקן הכתיב ל«בין-אישיים».',
  'glossary',
  '{}',
  ARRAY['hospitalization', 'voluntary_hosp', 'involuntary_hosp', 'cptsd'],
  '172_glossary_hospitalization.sql'
)
ON CONFLICT (entry_key) DO NOTHING;

COMMIT;
