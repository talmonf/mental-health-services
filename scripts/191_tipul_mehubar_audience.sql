-- Migration 191 (31 Dec 2026)
-- טיפול מחובר (row 807): the audience is children, youth, and adults from the religious and Haredi public.
-- Search for מטפל דתי or מטפלת דתיה then finds the card, as it already finds the other matching cards.
-- Same-day wording correction on a card added today: no audit entry.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

UPDATE directory_card_edits
SET public_fields = COALESCE(public_fields, '{}'::jsonb) || '{"target":"ילדים, נוער ומבוגרים מהציבור הדתי והחרדי"}'::jsonb,
    translations = jsonb_set(
      COALESCE(translations, '{}'::jsonb),
      '{en,target}',
      '"Children, youth, and adults from the religious and Haredi public"'::jsonb,
      true
    )
WHERE card_key = '807|||מרכז להתאמת מטפלים: פסיכותרפיה. בקליניקות המטפלים או בזום.';

COMMIT;
