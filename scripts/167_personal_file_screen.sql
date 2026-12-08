-- Migration 167 (8 Dec 2026)
-- Personal file screen: new address, immediate code step, wider grouped layout, English.
-- Audit wording approved with the plan on 08.12.2026.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

INSERT INTO site_audit_entries (entry_key, happened_at, title, description, area, card_keys, term_keys, migration)
VALUES (
  '2026-12-08-personal-file-screen',
  DATE '2026-12-08',
  'התיק האישי במסך חדש',
  'התיק האישי נמצא עכשיו בכתובת personal-file. מסך הקוד מופיע מיד, ומסביר שצריך ללחוץ כדי שהקוד יישלח. המסך רחב, עם תפריט מקובץ, מעבר לאנגלית, ומחיקה שקטה יותר. המשפט על ייצוא ה־ZIP פותח את ההורדה.',
  'ui',
  '{}',
  '{}',
  '167_personal_file_screen.sql'
)
ON CONFLICT (entry_key) DO NOTHING;

COMMIT;
