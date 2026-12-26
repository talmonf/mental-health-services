-- Migration 183 (26 Dec 2026)
-- מרכז רוני (row 806): emotional accompaniment in pregnancy and after birth.
-- One card, under טיפולים → טיפול רגשי and מרפאות בריאות הנפש.
-- Pin: רבי ישראל נג'ארה 59, ירושלים. OSM node 2613299750.
-- Audit wording approved with the plan on 26.12.2026.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

INSERT INTO directory_entries (
  entry_id, display_name, description, primary_category, category_keys, referral_codes
) VALUES (
  'מרכז_רוני_806',
  'מרכז רוני',
  'ליווי רגשי בהריון ואחרי לידה: פסיכותרפיה, וגם טיפול פסיכיאטרי לפי הצורך. במרפאה או בזום.',
  'treatments',
  ARRAY['treatments', 'mh_clinics']::text[],
  ARRAY['self_referral']::text[]
)
ON CONFLICT (entry_id) DO UPDATE SET
  display_name = EXCLUDED.display_name,
  description = EXCLUDED.description,
  primary_category = EXCLUDED.primary_category,
  category_keys = EXCLUDED.category_keys,
  referral_codes = EXCLUDED.referral_codes;

INSERT INTO directory_card_edits (
  row_id, card_key, entry_id, public_fields, translations, eligibility, indicators, sites, site_languages, public_edited_at
) VALUES (
  806,
  '806|||ליווי רגשי בהריון ואחרי לידה: פסיכותרפיה, וגם טיפול פסיכיאטרי לפי הצורך. במרפאה או בזום.',
  'מרכז_רוני_806',
  $card806${"org":"מרכז רוני","svc":"ליווי רגשי בהריון ואחרי לידה: פסיכותרפיה, וגם טיפול פסיכיאטרי לפי הצורך. במרפאה או בזום.","target":"נשים בהריון, ועד שנה אחרי לידה","region":"ירושלים, כל הארץ","founded":"","meeting":"both","cost":"עלות סמלית. שיחת היכרות בזום ללא עלות.","specialty":"דיכאון אחרי לידה, חרדה סביב הלידה, בייבי בלוז","approaches":"טיפול באומנות","languages":"","diseases":"","notes":"מבית אגודת אפרת. גם עיבוד חוויית לידה. מועדון יולדות עד חצי שנה מהלידה, במפגשים ברחבי הארץ. השירות מגיל 18.","tags":"","whatsapp":"972554605511","whatsappLabel":"וואטסאפ","web":"https://ronicenter.org.il/","webLabel":"","web2":"https://ronicenter.org.il/services/","webLabel2":"השירותים","add":"","addLabel":"","add2":"","addLabel2":"","add3":"","addLabel3":"","email":"pniot@ronicenter.org.il","emailLabel":"אימייל","emailShowAddress":false,"email2":"","emailLabel2":"","emailShowAddress2":false,"email3":"","emailLabel3":"","emailShowAddress3":false,"phone":"*9021","phoneLabel":"טלפון","phoneShowNumber":false,"phone2":"","phoneLabel2":"","phoneShowNumber2":false,"phone3":"","phoneLabel3":"","phoneShowNumber3":false,"phone4":"","phoneLabel4":"","phoneShowNumber4":false,"phone5":"","phoneLabel5":"","phoneShowNumber5":false,"phone6":"","phoneLabel6":"","phoneShowNumber6":false}$card806$::jsonb,
  $en806${"en":{"org":"מרכז רוני","svc":"Emotional accompaniment in pregnancy and after birth: psychotherapy, and psychiatric treatment when needed. At the clinic or on Zoom.","target":"Women in pregnancy, and up to a year after birth","region":"Jerusalem, nationwide","cost":"A symbolic fee. The introductory Zoom conversation is free.","specialty":"Postpartum depression, anxiety around birth, baby blues","approaches":"Art therapy","notes":"From Efrat association. Also processing of the birth experience. A mothers' club until six months after birth, with meetings around the country. The service is from age 18.","phoneLabel":"Phone","whatsappLabel":"WhatsApp","emailLabel":"Email","webLabel2":"Services","web":"https://ronicenter.org.il/","web2":"https://ronicenter.org.il/services/","siteLabels":["Jerusalem"],"siteAddresses":["59 Rabbi Israel Najara, Jerusalem"]}}$en806$::jsonb,
  $elig806${"age_min":18,"age_max":null,"sex":"female","location_mode":"any","regions":[],"diagnoses":["דיכאון אחרי לידה","חרדה סביב הלידה","בייבי בלוז"],"presenting_problems":["דיכאון אחרי לידה","חרדה סביב הלידה","בייבי בלוז"],"recognition":{"btl":"any","moh":"any","mod":"any","rehab_basket":"any"},"internal_notes":"26.12.2026: נבדק מול https://ronicenter.org.il/ ועמודי הבית, אודות, שירותים, שאלות נפוצות, יצירת קשר, פגישה ראשונה, מעקב, עזרה, מועדון יולדות, אירועים, מידע, אנשי מקצוע, עזרה דחופה, תנאי שימוש, פרטיות, נגישות, ומפת העמודים. השם באתר הוא מרכז רוני. אין שם באנגלית ואין עמוד באנגלית. מבית אגודת אפרת. אין שנת הקמה. הליווי: הערכה רגשית, פסיכותרפיה, ולפי הצורך טיפול אצל פסיכולוג או פסיכיאטר קליני. האתר לא כותב טיפול תרופתי במילים האלה. השיחה הראשונה בזום. בשאלות הנפוצות הליווי בשנה הראשונה אחרי הלידה במרפאה. מועדון היולדות במפגשים ברחבי הארץ, עד חצי שנה מהלידה, והמועדון הדיגיטלי אונליין. בתנאי השימוש מגיל 18. הכתובת: בית אפרת, רבי ישראל נג'ארה 59, ירושלים. סיכה: OSM node 2613299750, 31.7884276, 35.1911009. אין רחוב למפגשי המועדון, ולכן סיכה אחת. עלות סמלית, בסבסוד תרומות. השיחה הראשונה בזום ללא עלות. מחירי המפגשים לא על הכרטיס. טלפון *9021, וואטסאפ 055-460-5511, מייל pniot@ronicenter.org.il. בתנאי השימוש גם 02-5454-500 לשאלות על התנאים, והוא לא על הכרטיס. שעות המשרד, והמשפט שאינו קו משבר, לא על הכרטיס. לא על הכרטיס: ייעוץ תזונתי, ייעוץ גינקולוגי וסקסולוגי, ושמות הצוות. אגודת אפרת אינה כרטיס נפרד."}$elig806$::jsonb,
  $ind806${"offers":["care"],"whole_org":true,"funding":[{"channel":"free","terms":""},{"channel":"private","terms":""}],"referral":["self_referral"],"referral_source":"פנייה באתר, בטלפון, בוואטסאפ או באימייל.","ownership":"nonprofit","app":""}$ind806$::jsonb,
  '[{"label":"ירושלים","address":"רבי ישראל נג''ארה 59, ירושלים","lat":31.7884276,"lng":35.1911009,"phone":"","email":"","note":"","sort_order":0}]'::jsonb,
  '{"he":{"web":"https://ronicenter.org.il/","web2":"https://ronicenter.org.il/services/"}}'::jsonb,
  NULL
)
ON CONFLICT (card_key) DO NOTHING;

INSERT INTO directory_entry_locations (row_id, entry_id, label, address, lat, lng, sort_order)
SELECT c.row_id, c.entry_id, v.label, v.address, v.lat, v.lng, v.sort_order
FROM directory_card_edits c
JOIN (
  VALUES
    (806, 'ירושלים', 'רבי ישראל נג''ארה 59, ירושלים', 31.7884276::float8, 35.1911009::float8, 0)
) AS v(row_id, label, address, lat, lng, sort_order)
  ON v.row_id = c.row_id
WHERE c.card_key = '806|||ליווי רגשי בהריון ואחרי לידה: פסיכותרפיה, וגם טיפול פסיכיאטרי לפי הצורך. במרפאה או בזום.'
ON CONFLICT (row_id, label) DO UPDATE SET
  entry_id = EXCLUDED.entry_id,
  address = EXCLUDED.address,
  lat = EXCLUDED.lat,
  lng = EXCLUDED.lng,
  sort_order = EXCLUDED.sort_order;

INSERT INTO site_audit_entries (entry_key, happened_at, title, description, area, card_keys, term_keys, migration)
VALUES (
  '2026-12-26-roni-center',
  DATE '2026-12-26',
  'נוסף כרטיס למרכז רוני',
  'מרכז רוני, מבית אגודת אפרת: ליווי רגשי בהריון ואחרי לידה, במרפאה בירושלים או בזום. הכרטיס בטיפול רגשי ובמרפאות בריאות הנפש.',
  'cards',
  ARRAY['806|||ליווי רגשי בהריון ואחרי לידה: פסיכותרפיה, וגם טיפול פסיכיאטרי לפי הצורך. במרפאה או בזום.'],
  '{}',
  '183_roni_center.sql'
)
ON CONFLICT (entry_key) DO NOTHING;

COMMIT;
