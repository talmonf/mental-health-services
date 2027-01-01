-- Migration 196 (1 Jan 2027)
-- טל הנפש (row 49) and מטיבת״א (row 24): hidden search words so פסיכולוג דתי and פסיכולוג חרדי find the cards.
-- These are the other cards that already come up for מטפל דתי.
-- The words are not shown on the cards.
-- Search indexing fix: no audit entry.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

UPDATE directory_card_edits
SET public_fields = COALESCE(public_fields, '{}'::jsonb) || '{"tags":"פסיכולוג דתי, פסיכולוג חרדי"}'::jsonb
WHERE card_key = '49|||אינדקס מטפלים לציבור הדתי והאמוני: פסיכולוגים, עובדים סוציאליים, מטפלים באומנויות, ומטפלים זוגיים ומשפחתיים.';

UPDATE directory_card_edits
SET public_fields = COALESCE(public_fields, '{}'::jsonb) || '{"tags":"פסיכולוג דתי, פסיכולוג חרדי"}'::jsonb
WHERE card_key = '24|||סיוע רגשי, זוגי ומשפחתי, 24/6. בטלפון.';

COMMIT;
