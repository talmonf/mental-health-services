-- Migration 195 (1 Jan 2027)
-- טיפול מחובר (row 807): hidden search words so פסיכולוג דתי and פסיכולוג חרדי find the card.
-- The words are not shown on the card.
-- Search indexing fix: no audit entry.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

UPDATE directory_card_edits
SET public_fields = COALESCE(public_fields, '{}'::jsonb) || '{"tags":"פסיכולוג דתי, פסיכולוג חרדי"}'::jsonb
WHERE card_key = '807|||מרכז להתאמת מטפלים: פסיכותרפיה. בקליניקות המטפלים או בזום.';

COMMIT;
