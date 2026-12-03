-- Migration 166 (3 Dec 2026)
-- Day-program wording for the 15 cards script 142 left unchanged.
-- Wording approved on 03.12.2026. No audit entry.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

CREATE TEMP TABLE day_program_wording (
  row_id integer NOT NULL,
  unique_row boolean NOT NULL,
  old_key text NOT NULL,
  new_key text NOT NULL,
  fields jsonb NOT NULL,
  en jsonb NOT NULL,
  note text NOT NULL
);

INSERT INTO day_program_wording (row_id, unique_row, old_key, new_key, fields, en, note)
VALUES
  (315, true, '315|||טיפול יום ואשפוז יום למבוגרים, וטיפול יום לקטינים בבית ספר שקד', '315|||טיפול יום לילדים ולנוער: אבחון פסיכיאטרי וטיפול רפואי, וגם פסיכותרפיה. במרפאה.', '{"svc":"טיפול יום לילדים ולנוער: אבחון פסיכיאטרי וטיפול רפואי, וגם פסיכותרפיה. במרפאה.","target":"ילדים ונוער, גיל 6 עד 18","cost":"קופת החולים (טופס 17)","meeting":"in_person","notes":"הלימודים במרכז החינוכי שקד. גם הדרכת הורים. גם טיפול יום ואשפוז יום למבוגרים, לפי רשימת הפורטל, בלי דף יחידה.","phone":"08-6745510","phoneLabel":"שקד","phoneShowNumber":false,"phone2":"08-6745103","phoneLabel2":"מבוגרים","phoneShowNumber2":false}'::jsonb, '{"svc":"Day treatment for children and youth: psychiatric assessment and medical care, and also psychotherapy. At the clinic.","target":"Children and youth, ages 6 to 18","region":"Ashkelon","cost":"A health fund (form 17)","notes":"Schooling is at the Shaked education center. Also parent guidance. Also adult day treatment and day hospitalization, according to the portal list, with no unit page.","phoneLabel":"Shaked","phoneLabel2":"Adults"}'::jsonb, '03.12.2026: הפירוט על ילדים ונוער הוא מכתבה ממומנת, לא מדף בית החולים. בכתבה גם טווח של 5 עד 17 לאשפוז יום, והכרטיס משתמש ב-6 עד 18. המבוגרים לפי רשימת הפורטל. הניסוח אושר עם אצוות טיפול היום.'),
  (316, true, '316|||טיפול יום ואשפוז יום', '316|||טיפול יום ואשפוז יום. במרפאה.', '{"svc":"טיפול יום ואשפוז יום. במרפאה.","target":"כל הגילאים","meeting":"in_person","notes":"","phone":"04-6828475","phoneLabel":"טלפון","phoneShowNumber":false,"phone2":"","phoneLabel2":"","phoneShowNumber2":false,"web":""}'::jsonb, '{"svc":"Day treatment and day hospitalization. At the clinic.","target":"All ages","region":"Safed","notes":"","phone":"04-6828475","phoneLabel":"Phone"}'::jsonb, '03.12.2026: הרשימה שנפתחה מציגה 04-6828475. 04-6828067 לא הופיע בה, וירד. ziv.org.il אינו אתר בית החולים, וירד. הניסוח אושר עם אצוות טיפול היום.'),
  (317, true, '317|||טיפול יום למבוגרים', '317|||טיפול יום למבוגרים. במרפאה.', '{"svc":"טיפול יום למבוגרים. במרפאה.","target":"מבוגרים","meeting":"in_person","notes":"הכתובת ברשימה היא טרומפלדור 37. המרכז עצמו בדוכיפת 2.","phoneLabel":"טלפון","phoneShowNumber":false}'::jsonb, '{"svc":"Adult day treatment. At the clinic.","target":"Adults","region":"Acre","notes":"The address on the list is 37 Trumpeldor. The center itself is at 2 Dukhifat.","phoneLabel":"Phone"}'::jsonb, '03.12.2026: לא נפתח דף יחידה. הטלפון והגיל מרשימת הפורטל. הניסוח אושר עם אצוות טיפול היום.'),
  (318, true, '318|||טיפול יום ואשפוז יום למבוגרים', '318|||טיפול יום ואשפוז יום למבוגרים. במרפאה.', '{"svc":"טיפול יום ואשפוז יום למבוגרים. במרפאה.","target":"מבוגרים","meeting":"in_person","notes":"שדרות יצחק רבין. ברשימה, טיפול היום מופיע גם תחת כללית.","phoneLabel":"טיפול יום","phoneShowNumber":false,"phoneLabel2":"אשפוז יום","phoneShowNumber2":false}'::jsonb, '{"svc":"Adult day treatment and day hospitalization. At the clinic.","target":"Adults","region":"Afula","notes":"Yitzhak Rabin Boulevard. On the list, the day treatment also appears under Clalit.","phoneLabel":"Day treatment","phoneLabel2":"Day hospitalization"}'::jsonb, '03.12.2026: לא נפתח דף יחידה. שני הטלפונים הם שתי שורות ברשימת הפורטל. הניסוח אושר עם אצוות טיפול היום.'),
  (319, true, '319|||אשפוז יום למבוגרים', '319|||אשפוז יום למבוגרים. במרפאה.', '{"svc":"אשפוז יום למבוגרים. במרפאה.","target":"מבוגרים","meeting":"in_person","notes":"","phoneLabel":"טלפון","phoneShowNumber":false}'::jsonb, '{"svc":"Adult day hospitalization. At the clinic.","target":"Adults","region":"Nazareth","notes":"","phoneLabel":"Phone"}'::jsonb, '03.12.2026: לא נפתח דף יחידה. הטלפון והגיל מרשימת הפורטל. הניסוח אושר עם אצוות טיפול היום.'),
  (320, true, '320|||אשפוז יום לקטינים', '320|||אשפוז יום לקטינים. במרפאה.', '{"svc":"אשפוז יום לקטינים. במרפאה.","target":"קטינים","meeting":"in_person","notes":"","phoneLabel":"","phoneShowNumber":false,"phoneLabel2":"","phoneShowNumber2":false}'::jsonb, '{"svc":"Day hospitalization for minors. At the clinic.","target":"Minors","region":"Nahariya","notes":""}'::jsonb, '03.12.2026: לא נפתח דף יחידה. הרשימה אינה מבחינה בין שני הטלפונים. הניסוח אושר עם אצוות טיפול היום.'),
  (321, true, '321|||טיפול יום למבוגרים במרכז לבריאות הנפש', '321|||טיפול יום למבוגרים. במרפאה.', '{"svc":"טיפול יום למבוגרים. במרפאה.","target":"מבוגרים","meeting":"in_person","notes":"","phoneLabel":"טלפון","phoneShowNumber":false}'::jsonb, '{"svc":"Adult day treatment. At the clinic.","target":"Adults","region":"Beer Sheva","notes":"","phoneLabel":"Phone"}'::jsonb, '03.12.2026: רשימת הדרום לא נפתחה. הטלפון נשאר כפי שכבר נרשם ממנה. הניסוח אושר עם אצוות טיפול היום.'),
  (322, true, '322|||טיפול יום למבוגרים', '322|||טיפול יום למבוגרים. במרפאה.', '{"svc":"טיפול יום למבוגרים. במרפאה.","target":"מבוגרים","meeting":"in_person","notes":"ברשימה השורה מופיעה גם תחת כללית.","phoneLabel":"טלפון","phoneShowNumber":false}'::jsonb, '{"svc":"Adult day treatment. At the clinic.","target":"Adults","region":"Beer Sheva","notes":"On the list, the row also appears under Clalit.","phoneLabel":"Phone"}'::jsonb, '03.12.2026: רשימת הדרום לא נפתחה. הטלפון נשאר כפי שכבר נרשם ממנה. הניסוח אושר עם אצוות טיפול היום.'),
  (323, true, '323|||טיפול יום למבוגרים', '323|||טיפול יום למבוגרים. במרפאה.', '{"svc":"טיפול יום למבוגרים. במרפאה.","target":"מבוגרים","region":"לוד","meeting":"in_person","notes":"השם ברשימה הוא באר יעקב. הכתובת היא מודיעין 4.","phoneLabel":"טלפון","phoneShowNumber":false}'::jsonb, '{"svc":"Adult day treatment. At the clinic.","target":"Adults","region":"Lod","notes":"The name on the list is Beer Yaakov. The address is 4 Modiin.","phoneLabel":"Phone"}'::jsonb, '03.12.2026: לא נפתח דף יחידה. השם והכתובת מרשימת הפורטל. הניסוח אושר עם אצוות טיפול היום.'),
  (324, true, '324|||טיפול יום למבוגרים ואשפוז יום', '324|||טיפול יום למבוגרים, וגם אשפוז יום. במרפאה.', '{"svc":"טיפול יום למבוגרים, וגם אשפוז יום. במרפאה.","target":"מבוגרים","meeting":"in_person","notes":"אשפוז היום ברשימה הוא לכל הגילאים. מרכז הייעוץ למשפחות בכרטיס נפרד.","phoneLabel":"","phoneShowNumber":false,"phoneLabel2":"","phoneShowNumber2":false}'::jsonb, '{"svc":"Adult day treatment, and also day hospitalization. At the clinic.","target":"Adults","region":"Hod Hasharon","notes":"Day hospitalization on the list is for all ages. The family counseling center is a separate card."}'::jsonb, '03.12.2026: לא נפתח דף יחידה. הקישור הפנימי לכרטיס המשפחות ירד. הניסוח אושר עם אצוות טיפול היום.'),
  (325, true, '325|||אשפוז יום לקטינים', '325|||אשפוז יום לקטינים. במרפאה.', '{"svc":"אשפוז יום לקטינים. במרפאה.","target":"קטינים","meeting":"in_person","notes":"","phoneLabel":"טלפון","phoneShowNumber":false}'::jsonb, '{"svc":"Day hospitalization for minors. At the clinic.","target":"Minors","region":"Petah Tikva","notes":"","phoneLabel":"Phone"}'::jsonb, '03.12.2026: דף הרפואה הפסיכולוגית בשניידר אינו מתאר אשפוז יום. הטלפון מרשימת הפורטל. הניסוח אושר עם אצוות טיפול היום.'),
  (326, true, '326|||טיפול יום למבוגרים', '326|||טיפול יום למבוגרים. במרפאה.', '{"svc":"טיפול יום למבוגרים. במרפאה.","target":"מבוגרים","meeting":"in_person","notes":"קרן קיימת 15.","phoneLabel":"טלפון","phoneShowNumber":false}'::jsonb, '{"svc":"Adult day treatment. At the clinic.","target":"Adults","region":"Bat Yam","notes":"15 Keren Kayemet.","phoneLabel":"Phone"}'::jsonb, '03.12.2026: לא נפתח דף יחידה. 03-5552620 הוא קו המרפאה, ולא עלה. הניסוח אושר עם אצוות טיפול היום.'),
  (327, true, '327|||טיפול יום למבוגרים של כללית', '327|||טיפול יום למבוגרים. במרפאה.', '{"svc":"טיפול יום למבוגרים. במרפאה.","target":"מבוגרים","cost":"כללית","meeting":"in_person","notes":"בארי 5.","phoneLabel":"טלפון","phoneShowNumber":false}'::jsonb, '{"svc":"Adult day treatment. At the clinic.","target":"Adults","region":"Bnei Brak","cost":"Clalit","notes":"5 Beeri.","phoneLabel":"Phone"}'::jsonb, '03.12.2026: לא נפתח דף יחידה. הכתובת והשיוך לכללית מרשימת הפורטל. הניסוח אושר עם אצוות טיפול היום.'),
  (328, true, '328|||אשפוז יום במחלקת ילדים', '328|||אשפוז יום. במרפאה.', '{"svc":"אשפוז יום. במרפאה.","target":"כל הגילאים","meeting":"in_person","notes":"המיקום ברשימה הוא בניין הילדים.","phoneLabel":"טלפון","phoneShowNumber":false}'::jsonb, '{"svc":"Day hospitalization. At the clinic.","target":"All ages","region":"Tel Hashomer","notes":"The place on the list is the children building.","phoneLabel":"Phone"}'::jsonb, '03.12.2026: לא נפתח דף יחידה. הגיל והמיקום מרשימת הפורטל. הניסוח אושר עם אצוות טיפול היום.'),
  (334, true, '334|||טיפול יום למבוגרים', '334|||בית מאזן: מעקב פסיכיאטרי, וגם טיפול רגשי. בשהייה בבית.', '{"svc":"בית מאזן: מעקב פסיכיאטרי, וגם טיפול רגשי. בשהייה בבית.","target":"מבוגרים מגיל 18","cost":"משרד הביטחון למי שהוכר, או פרטי","specialty":"חרדה, דיכאון, פסיכוזה, פוסט־טראומה","meeting":"in_person","notes":"עד עשרה דיירים. באתר כתוב שאין עדיין הסכם עם קופות החולים. מכבי עדיין רושמת טיפול יום למבוגרים, בקרן היסוד 44.","phoneLabel":"עמרי","phoneShowNumber":false,"phoneLabel2":"מאור","phoneShowNumber2":false,"emailLabel":"אימייל","emailShowAddress":false,"web":"https://regaim-home.com/","webLabel":"","web2":"https://www.maccabi4u.co.il/eligibilites/64533/","webLabel2":"מכבי"}'::jsonb, '{"svc":"A balancing home: psychiatric follow-up, and also emotional care. A stay at the home.","target":"Adults aged 18 and over","region":"Migdal HaEmek","cost":"The Ministry of Defense for a person who has been recognized, or private","specialty":"Anxiety, depression, psychosis, PTSD","notes":"Up to ten residents. The site says there is still no agreement with the health funds. Maccabi still lists adult day treatment, at 44 Keren Hayesod.","phoneLabel":"Omri","phoneLabel2":"Maor","emailLabel":"Email","webLabel2":"Maccabi"}'::jsonb, '03.12.2026: האתר מתאר בית מאזן וכותב שאין הסכם עם קופות החולים. מכבי, נכון ליולי 2026, עדיין רושמת טיפול יום. הניסוח אושר עם אצוות טיפול היום.');

UPDATE site_audit_entries s
SET card_keys = (
  SELECT COALESCE(array_agg(
    COALESCE((SELECT w.new_key FROM day_program_wording w WHERE w.old_key = k), k)
    ORDER BY ord
  ), '{}')
  FROM unnest(s.card_keys) WITH ORDINALITY AS u(k, ord)
)
WHERE EXISTS (
  SELECT 1
  FROM unnest(s.card_keys) k
  JOIN day_program_wording w ON w.old_key = k
);

UPDATE directory_card_edits c
SET card_key = w.new_key,
    public_fields = COALESCE(c.public_fields, '{}'::jsonb) || w.fields,
    translations = jsonb_set(
      COALESCE(c.translations, '{}'::jsonb),
      '{en}',
      COALESCE(c.translations->'en', '{}'::jsonb) || w.en,
      true
    ),
    eligibility = jsonb_set(
      COALESCE(c.eligibility, '{}'::jsonb),
      '{internal_notes}',
      to_jsonb(
        CASE
          WHEN COALESCE(c.eligibility->>'internal_notes', '') = '' THEN w.note
          ELSE rtrim(c.eligibility->>'internal_notes') || E'\n\n' || w.note
        END
      ),
      true
    ),
    public_edited_at = now(),
    updated_at = now()
FROM day_program_wording w
WHERE c.card_key = w.old_key
   OR (
     w.unique_row
     AND c.row_id = w.row_id
     AND (SELECT count(*) FROM directory_card_edits d WHERE d.row_id = w.row_id) = 1
   );

UPDATE directory_entries e
SET display_name = c.public_fields->>'org',
    description = c.public_fields->>'svc'
FROM directory_card_edits c
JOIN day_program_wording w ON w.new_key = c.card_key
WHERE e.entry_id = c.entry_id;

COMMIT;
