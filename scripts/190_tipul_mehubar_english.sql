-- Migration 190 (31 Dec 2026)
-- טיפול מחובר (row 807): the English website button opens the English page.
-- https://www.yoavarielevy.co.il/jewish-frum-therapist
-- The Hebrew card keeps the Hebrew homepage.
-- Same-day link change on a card added today: no audit entry.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

UPDATE directory_card_edits
SET site_languages = '{"he":{"web":"https://www.yoavarielevy.co.il/"},"en":{"web":"https://www.yoavarielevy.co.il/jewish-frum-therapist"}}'::jsonb,
    translations = jsonb_set(
      COALESCE(translations, '{}'::jsonb),
      '{en}',
      COALESCE(translations->'en', '{}'::jsonb) || '{"web":"https://www.yoavarielevy.co.il/jewish-frum-therapist"}'::jsonb,
      true
    )
WHERE card_key = '807|||מרכז להתאמת מטפלים: פסיכותרפיה. בקליניקות המטפלים או בזום.';

COMMIT;
