-- Migration 180 (18 Dec 2026)
-- Audit log: glossary and category links to the site guides, and the guides index.
-- Description approved with the glossary guide-links plan on 18.12.2026.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

INSERT INTO site_audit_entries (entry_key, happened_at, title, description, area, card_keys, term_keys, migration)
VALUES (
  '2026-12-18-glossary-guides',
  DATE '2026-12-18',
  'מדריכים מתוך המילון',
  'במונחים שיש להם מדריך באתר נוסף קישור לקריאה. כשיש כמה מדריכים לאותו מונח, הם מופיעים ברשימה עם שם קצר לכל אחד. בקטגוריות עזרה דחופה, איתור מטפלים, תמיכה למשפחות, נוער, טראומה והתמכרויות נוסף קישור למדריך שמתאים לקטגוריה. נוסף גם עמוד שמרכז את כל המדריכים, עם קישור לידו בכפתור המילון.',
  'glossary',
  '{}',
  ARRAY['eating_disorders', 'ocd', 'postpartum_depression', 'psychologist', 'psychiatrist', 'anxiety', 'depression', 'ptsd', 'trauma', 'addictions', 'family_support', 'adhd', 'family_doctor', 'resilience_center', 'eran', 'crisis_team'],
  '180_glossary_guides.sql'
)
ON CONFLICT (entry_key) DO NOTHING;

COMMIT;
