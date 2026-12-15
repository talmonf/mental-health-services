-- Migration 176 (15 Dec 2026)
-- צומת לב (row 799): a private center. The card covers emotional therapy and parent guidance only.
-- One card, under טיפולים → טיפול רגשי.
-- 175_housing_type_other.sql already exists, so this is 176.
-- The homepage names Tel Aviv, Haifa, and Jerusalem. The only street on the site is צביה ויצחק 1, חיפה.
-- OSM has the street and no house number. The pin is the site's own Waze link, ll.32.79434,34.965556.
-- The assessments page does describe a general psychiatric assessment, and psychiatrists on the staff
-- assess autism, ADHD, and mental state. The owner limited the card to טיפול רגשי and הדרכת הורים
-- the same day, so assessments, medication, and neurofeedback are not on the card.
-- Audit wording updated the same day to match. One entry, not a second one.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

INSERT INTO directory_entries (
  entry_id, display_name, description, primary_category, category_keys, referral_codes
) VALUES (
  'צומת_לב_799',
  'צומת לב',
  'מרכז פרטי: פסיכותרפיה, וגם הדרכת הורים. במרפאה.',
  'treatments',
  ARRAY['treatments']::text[],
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
  799,
  '799|||מרכז פרטי: פסיכותרפיה, וגם הדרכת הורים. במרפאה.',
  'צומת_לב_799',
  $card799${"org":"צומת לב","svc":"מרכז פרטי: פסיכותרפיה, וגם הדרכת הורים. במרפאה.","target":"ילדים, נוער ומבוגרים","region":"תל אביב, חיפה, ירושלים","founded":"","meeting":"in_person","cost":"פרטי. שיחה ראשונית ללא עלות.","specialty":"","approaches":"CBT, טיפול דינמי, טיפול משפחתי, טיפול קבוצתי, טיפול בבעלי חיים","languages":"","diseases":"","notes":"הטיפול הקבוצתי עד שמונה. יש מענה בערבית.","tags":"","whatsapp":"972522429555","whatsappLabel":"וואטסאפ","web":"https://tlevltd.com/","webLabel":"","web2":"https://tlevltd.com/%D7%98%D7%99%D7%A4%D7%95%D7%9C-%D7%A8%D7%92%D7%A9%D7%99/","webLabel2":"טיפול רגשי","add":"https://tlevltd.com/%D7%94%D7%93%D7%A8%D7%9B%D7%AA-%D7%94%D7%95%D7%A8%D7%99%D7%9D/","addLabel":"הדרכת הורים","add2":"https://www.facebook.com/tlevltd","addLabel2":"פייסבוק","add3":"","addLabel3":"","email":"office@tlevltd.com","emailLabel":"אימייל","emailShowAddress":false,"email2":"","emailLabel2":"","emailShowAddress2":false,"email3":"","emailLabel3":"","emailShowAddress3":false,"phone":"052-2429555","phoneLabel":"טלפון","phoneShowNumber":false,"phone2":"","phoneLabel2":"","phoneShowNumber2":false,"phone3":"","phoneLabel3":"","phoneShowNumber3":false,"phone4":"","phoneLabel4":"","phoneShowNumber4":false,"phone5":"","phoneLabel5":"","phoneShowNumber5":false,"phone6":"","phoneLabel6":"","phoneShowNumber6":false}$card799$::jsonb,
  $en799${"en":{"org":"צומת לב","svc":"A private center: psychotherapy, and also parent guidance. At the clinic.","target":"Children, youth, and adults","region":"Tel Aviv, Haifa, and Jerusalem","cost":"Private. The first conversation is free.","approaches":"CBT, dynamic therapy, family therapy, group therapy, animal-assisted therapy","notes":"Group therapy is for up to eight people. Care is also available in Arabic.","phoneLabel":"Phone","whatsappLabel":"WhatsApp","emailLabel":"Email","webLabel2":"Emotional therapy","addLabel":"Parent guidance","addLabel2":"Facebook","web":"https://tlevltd.com/","web2":"https://tlevltd.com/%D7%98%D7%99%D7%A4%D7%95%D7%9C-%D7%A8%D7%92%D7%A9%D7%99/","add":"https://tlevltd.com/%D7%94%D7%93%D7%A8%D7%9B%D7%AA-%D7%94%D7%95%D7%A8%D7%99%D7%9D/","add2":"https://www.facebook.com/tlevltd","siteLabels":["Haifa"],"siteAddresses":["1 Tzvia VeYitzhak, Haifa"]}}$en799$::jsonb,
  $elig799${"age_min":null,"age_max":null,"sex":"any","location_mode":"any","regions":[],"diagnoses":[],"presenting_problems":[],"recognition":{"btl":"any","moh":"any","mod":"any","rehab_basket":"any"},"internal_notes":"15.12.2026: נבדק מול https://tlevltd.com/ , https://tlevltd.com/about/ , https://tlevltd.com/contact/ , עמוד טיפול וייעוץ, טיפול רגשי, הדרכת הורים, קבוצות, מתבגרים, אוטיזם, מחוננים, אבחונים, הפרעת קשב, ביופידבק ונוירופידבק, הצוות, תנאי השימוש ומדיניות הפרטיות. השם באתר הוא צומת לב. אין שם באנגלית ואין עמוד באנגלית. בדף הבית: תל אביב, חיפה וירושלים, ושיחה ראשונית ללא עלות. הכתובת היחידה באתר היא צביה ויצחק 1, חיפה. אין מספר בית ב-OSM. הסיכה מהקישור לווייז באתר, https://waze.com/ul/hsvbfedj0u , ll.32.79434,34.965556. כתובות של תל אביב ושל ירושלים שמופיעות רק במדריך צד שלישי לא על הכרטיס. אין זום. אין שנת הקמה. הטלפון 052-2429555, הוואטסאפ אותו מספר, והמייל office@tlevltd.com. פייסבוק https://www.facebook.com/tlevltd . עמוד האבחונים מתאר גם אבחון פסיכיאטרי של מצב נפשי והפרעות התנהגות, לא רק אוטיזם. בצוות פסיכיאטר ילדים ופסיכיאטר מבוגרים, והם מאבחנים אוטיזם, קשב, ועושים הערכה פסיכיאטרית. פסיכיאטר המבוגרים גם במעקב. בעמוד הקשב יש המלצה לטיפול תרופתי. 15.12.2026: בעל האתר ביקש שהכרטיס יכלול רק טיפול רגשי והדרכת הורים. האבחונים, הקשב, האוטיזם, הנוירופידבק, וההמלצה התרופתית לא על הכרטיס. הכרטיס בטיפול רגשי. הטיפול הקבוצתי עד שמונה מעמוד האודות. מענה בערבית אצל פסיכולוגית אחת בצוות, שגם מטפלת ומדריכה הורים. לא על הכרטיס: סקילסקול, זכיינות, תזונה, ספורט, רפואה אלטרנטיבית, אבחון דידקטי, הוראה מתקנת, קלינאות תקשורת, פרחי באך, ומחירי הסדנאות."}$elig799$::jsonb,
  $ind799${"offers":["care"],"whole_org":true,"funding":[{"channel":"free","terms":""},{"channel":"private","terms":""}],"referral":["self_referral"],"referral_source":"פנייה באתר, בטלפון, בוואטסאפ או באימייל.","ownership":"private","app":""}$ind799$::jsonb,
  '[{"label":"חיפה","address":"צביה ויצחק 1, חיפה","lat":32.79434,"lng":34.965556,"phone":"","email":"","note":"","sort_order":0}]'::jsonb,
  '{"he":{"web":"https://tlevltd.com/","web2":"https://tlevltd.com/%D7%98%D7%99%D7%A4%D7%95%D7%9C-%D7%A8%D7%92%D7%A9%D7%99/","add":"https://tlevltd.com/%D7%94%D7%93%D7%A8%D7%9B%D7%AA-%D7%94%D7%95%D7%A8%D7%99%D7%9D/","add2":"https://www.facebook.com/tlevltd"}}'::jsonb,
  NULL
)
ON CONFLICT (card_key) DO NOTHING;

INSERT INTO directory_entry_locations (row_id, entry_id, label, address, lat, lng, sort_order)
SELECT c.row_id, c.entry_id, v.label, v.address, v.lat, v.lng, v.sort_order
FROM directory_card_edits c
JOIN (
  VALUES
    (799, 'חיפה', 'צביה ויצחק 1, חיפה', 32.79434::float8, 34.965556::float8, 0)
) AS v(row_id, label, address, lat, lng, sort_order)
  ON v.row_id = c.row_id
WHERE c.card_key = '799|||מרכז פרטי: פסיכותרפיה, וגם הדרכת הורים. במרפאה.'
ON CONFLICT (row_id, label) DO UPDATE SET
  entry_id = EXCLUDED.entry_id,
  address = EXCLUDED.address,
  lat = EXCLUDED.lat,
  lng = EXCLUDED.lng,
  sort_order = EXCLUDED.sort_order;

INSERT INTO site_audit_entries (entry_key, happened_at, title, description, area, card_keys, term_keys, migration)
VALUES (
  '2026-12-15-tzomet-lev',
  DATE '2026-12-15',
  'נוסף כרטיס לצומת לב',
  'צומת לב: פסיכותרפיה והדרכת הורים, במרפאה. הכרטיס בטיפול רגשי.',
  'cards',
  ARRAY['799|||מרכז פרטי: פסיכותרפיה, וגם הדרכת הורים. במרפאה.'],
  '{}',
  '176_tzomet_lev.sql'
)
ON CONFLICT (entry_key) DO NOTHING;

COMMIT;
