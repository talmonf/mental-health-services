-- Migration 187 (29 Dec 2026)
-- מרכז ד״ר טל (row 346): the existing card, updated from the current site.
-- The Tel Aviv clinic is added: חיים לבנון 63. OSM has no house number on that street.
-- The site places the clinic in the student dorms, at the corner of Einstein 68.
-- Pin: OSM way 98099028, Einstein Dormitories, 32.1123623, 34.8010899.
-- Jerusalem and Haifa keep the pins from migration 140.
-- Region stays תל אביב, ירושלים, חיפה. With three branch labels that match, the card hides the אזור line.
-- No audit entry: the owner asked not to record one.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

UPDATE site_audit_entries s
SET card_keys = (
  SELECT COALESCE(array_agg(
    CASE
      WHEN k = '346|||מרכז פרטי לתמיכה רגשית ונפשית: אבחון וטיפול תרופתי, וגם פסיכותרפיה. במרפאה.'
        THEN '346|||מרכז פרטי לתמיכה רגשית ונפשית: אבחון וטיפול תרופתי, וגם פסיכותרפיה. במרפאה או בזום.'
      ELSE k
    END
    ORDER BY ord
  ), '{}')
  FROM unnest(s.card_keys) WITH ORDINALITY AS u(k, ord)
)
WHERE '346|||מרכז פרטי לתמיכה רגשית ונפשית: אבחון וטיפול תרופתי, וגם פסיכותרפיה. במרפאה.' = ANY (s.card_keys);

UPDATE directory_card_edits
SET card_key = '346|||מרכז פרטי לתמיכה רגשית ונפשית: אבחון וטיפול תרופתי, וגם פסיכותרפיה. במרפאה או בזום.',
    public_fields = COALESCE(public_fields, '{}'::jsonb) || $card346${"org":"מרכז ד״ר טל","svc":"מרכז פרטי לתמיכה רגשית ונפשית: אבחון וטיפול תרופתי, וגם פסיכותרפיה. במרפאה או בזום.","target":"ילדים, נוער ומבוגרים","region":"תל אביב, ירושלים, חיפה","founded":"2006","meeting":"both","cost":"פרטי. מאוחדת ולאומית משתתפות באופן חלקי, עם חלק מהמטפלים.","specialty":"חרדה, OCD, דיכאון, פוסט־טראומה, קשב, אוטיזם, התמכרויות, סכיזופרניה, פסיכוזה, הפרעות אכילה","approaches":"טיפול דינמי, CBT, DBT, EMDR, ACT, PE","languages":"","notes":"גם טיפול זוגי ומשפחתי, והדרכת הורים. יש מענה גם באנגלית וברוסית. הדרכת הורים גם באשקלון.","whatsapp":"97236413483","whatsappLabel":"וואטסאפ","web":"https://www.drtal.co.il/","phone":"03-6413483","phoneLabel":"טלפון","phoneShowNumber":false,"email":"mail@drtal.co.il","emailLabel":"אימייל","emailShowAddress":false}$card346$::jsonb,
    translations = jsonb_set(
      COALESCE(translations, '{}'::jsonb),
      '{en}',
      COALESCE(translations->'en', '{}'::jsonb) || $en346${"org":"Dr. Tal Center","svc":"Private center for emotional and mental support: assessment and medication, and also psychotherapy. At the clinic or on Zoom.","target":"Children, youth, and adults","region":"Tel Aviv, Jerusalem, Haifa","founded":"2006","cost":"Private. Meuhedet and Leumit contribute in part, with some of the therapists.","specialty":"Anxiety, OCD, depression, post-trauma, ADHD, autism, addictions, schizophrenia, psychosis, eating disorders","approaches":"Dynamic therapy, CBT, DBT, EMDR, ACT, PE","notes":"Also couples and family therapy, and parent guidance. Care is also available in English and Russian. Parent guidance is also in Ashkelon.","phoneLabel":"Phone","whatsappLabel":"WhatsApp","emailLabel":"Email","web":"https://www.drtal.co.il/","siteLabels":["Tel Aviv","Jerusalem","Haifa"],"siteAddresses":["63 Chaim Levanon St, Tel Aviv","43a Emek Refaim St, Jerusalem","68 Moriah Blvd, Haifa"]}$en346$::jsonb,
      true
    ),
    sites = $sites346$[
      {"label":"תל אביב","address":"חיים לבנון 63, תל אביב","lat":32.1123623,"lng":34.8010899,"phone":"","email":"","note":"","sort_order":0},
      {"label":"ירושלים","address":"עמק רפאים 43א, ירושלים","lat":31.7619324,"lng":35.2179409,"phone":"","email":"","note":"","sort_order":1},
      {"label":"חיפה","address":"שדרות מוריה 68, חיפה","lat":32.7950503,"lng":34.9847309,"phone":"","email":"","note":"","sort_order":2}
    ]$sites346$::jsonb,
    eligibility = jsonb_set(
      jsonb_set(
        jsonb_set(
          COALESCE(eligibility, '{}'::jsonb),
          '{diagnoses}',
          '["חרדה","OCD","דיכאון","פוסט־טראומה","קשב","אוטיזם","התמכרויות","סכיזופרניה","פסיכוזה","הפרעות אכילה"]'::jsonb,
          true
        ),
        '{presenting_problems}',
        '["חרדה","OCD","דיכאון","פוסט־טראומה","קשב","אוטיזם","התמכרויות","סכיזופרניה","פסיכוזה","הפרעות אכילה"]'::jsonb,
        true
      ),
      '{internal_notes}',
      to_jsonb(
        CASE
          WHEN COALESCE(eligibility->>'internal_notes', '') = '' THEN $note346$29.12.2026: נבדק מול https://www.drtal.co.il/ ועמודי הבית, אודות הקליניקה, שאלות ותשובות, צור קשר, הוראות הגעה, סניף תל אביב, סניף ירושלים, סניף חיפה, פגישה ראשונה, טיפול בזום, ייעוץ פסיכיאטרי, הצוות, תנאי שימוש, פרטיות, נגישות, ומפת האתר. אין עמוד באנגלית שעובד. השם באתר הוא מרכז ד״ר טל. דף הבית כותב שהמרכז פועל משנת 2006. שלוש קליניקות: חיים לבנון 63 בתל אביב, עמק רפאים 43א בירושלים, שדרות מוריה 68 בחיפה. בדף הבית גם סניף להדרכת הורים באשקלון, בלי רחוב, ולכן בלי סיכה. שוהם ומודיעין מופיעים רק בסוף כמה מאמרים, בלי כתובת ובלי דף הסניפים, ולא על הכרטיס. סיכת תל אביב: OSM way 98099028, מעונות איינשטיין, 32.1123623, 34.8010899. ירושלים: OSM node 1754181273. חיפה: OSM way 135731362. בזום: פסיכותרפיה, חלק מההדרכות המשפחתיות, ומעקב פסיכיאטרי. טלפון וואטסאפ 03-6413483, מייל mail@drtal.co.il. בשאלות הנפוצות מאוחדת ולאומית משתתפות באופן חלקי עם חלק מהמטפלים. טלפון רכזת הנגישות, תא הדואר, שעות הפתיחה ושמות הצוות לא על הכרטיס.$note346$
          ELSE rtrim(eligibility->>'internal_notes') || E'\n\n' || $note346$29.12.2026: נבדק מול https://www.drtal.co.il/ ועמודי הבית, אודות הקליניקה, שאלות ותשובות, צור קשר, הוראות הגעה, סניף תל אביב, סניף ירושלים, סניף חיפה, פגישה ראשונה, טיפול בזום, ייעוץ פסיכיאטרי, הצוות, תנאי שימוש, פרטיות, נגישות, ומפת האתר. אין עמוד באנגלית שעובד. השם באתר הוא מרכז ד״ר טל. דף הבית כותב שהמרכז פועל משנת 2006. שלוש קליניקות: חיים לבנון 63 בתל אביב, עמק רפאים 43א בירושלים, שדרות מוריה 68 בחיפה. בדף הבית גם סניף להדרכת הורים באשקלון, בלי רחוב, ולכן בלי סיכה. שוהם ומודיעין מופיעים רק בסוף כמה מאמרים, בלי כתובת ובלי דף הסניפים, ולא על הכרטיס. סיכת תל אביב: OSM way 98099028, מעונות איינשטיין, 32.1123623, 34.8010899. ירושלים: OSM node 1754181273. חיפה: OSM way 135731362. בזום: פסיכותרפיה, חלק מההדרכות המשפחתיות, ומעקב פסיכיאטרי. טלפון וואטסאפ 03-6413483, מייל mail@drtal.co.il. בשאלות הנפוצות מאוחדת ולאומית משתתפות באופן חלקי עם חלק מהמטפלים. טלפון רכזת הנגישות, תא הדואר, שעות הפתיחה ושמות הצוות לא על הכרטיס.$note346$
        END
      ),
      true
    ),
    indicators = $ind346${"offers":["care"],"whole_org":true,"funding":[{"channel":"hmo","terms":"partial"},{"channel":"private","terms":""}],"referral":["self_referral"],"referral_source":"פנייה באתר, בטלפון, בוואטסאפ או באימייל.","ownership":"private","app":""}$ind346$::jsonb,
    public_edited_at = now(),
    updated_at = now()
WHERE row_id = 346;

UPDATE directory_entries
SET display_name = 'מרכז ד״ר טל',
    description = 'מרכז פרטי לתמיכה רגשית ונפשית: אבחון וטיפול תרופתי, וגם פסיכותרפיה. במרפאה או בזום.',
    referral_codes = ARRAY['self_referral']::text[]
WHERE entry_id = 'מרכז_ד_ר_טל_346';

INSERT INTO directory_entry_locations (row_id, entry_id, label, address, lat, lng, sort_order)
SELECT c.row_id, c.entry_id, v.label, v.address, v.lat, v.lng, v.sort_order
FROM directory_card_edits c
JOIN (
  VALUES
    (346, 'תל אביב', 'חיים לבנון 63, תל אביב', 32.1123623::float8, 34.8010899::float8, 0),
    (346, 'ירושלים', 'עמק רפאים 43א, ירושלים', 31.7619324::float8, 35.2179409::float8, 1),
    (346, 'חיפה', 'שדרות מוריה 68, חיפה', 32.7950503::float8, 34.9847309::float8, 2)
) AS v(row_id, label, address, lat, lng, sort_order)
  ON v.row_id = c.row_id
WHERE c.row_id = 346
ON CONFLICT (row_id, label) DO UPDATE SET
  entry_id = EXCLUDED.entry_id,
  address = EXCLUDED.address,
  lat = EXCLUDED.lat,
  lng = EXCLUDED.lng,
  sort_order = EXCLUDED.sort_order;

COMMIT;
