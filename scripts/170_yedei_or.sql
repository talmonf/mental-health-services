-- Migration 170 (8 Dec 2026)
-- ידי אור / Yedei Or (row 797): psychotherapy, and mind-body treatments for people who are ill or housebound.
-- One card, under טיפולים → טיפול רגשי.
-- No published clinic address, so no pin.
-- Audit wording approved with the plan on 08.12.2026.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

INSERT INTO directory_entries (
  entry_id, display_name, description, primary_category, category_keys, referral_codes
) VALUES (
  'ידי_אור_797',
  'ידי אור',
  'פסיכותרפיה, וגם טיפולי גוף-נפש לחולים ולמרותקי בית. בבית, במרפאה או בזום.',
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
  797,
  '797|||פסיכותרפיה, וגם טיפולי גוף-נפש לחולים ולמרותקי בית. בבית, במרפאה או בזום.',
  'ידי_אור_797',
  $card797${"org":"ידי אור","svc":"פסיכותרפיה, וגם טיפולי גוף-נפש לחולים ולמרותקי בית. בבית, במרפאה או בזום.","target":"ילדים, נוער ומבוגרים, וגם חולים ומרותקי בית","region":"כל הארץ","founded":"2017","meeting":"both","cost":"הפסיכותרפיה בפרטי. טיפולי הגוף-נפש בעלות סמלית.","specialty":"","approaches":"","languages":"","diseases":"","notes":"הפסיכותרפיה אצל עובדים סוציאליים קליניים, פסיכולוגים, פסיכותרפיסטים ומטפלים באמנות. טיפולי הגוף-נפש שבועיים, בבית כשהניידות מוגבלת. [מי זכאי](https://www.yedeior.org/patients).","tags":"","whatsapp":"","whatsappLabel":"","web":"https://www.yedeior.org/","webLabel":"","web2":"","webLabel2":"","add":"https://www.yedeior.org/psychotherapy","addLabel":"פסיכותרפיה","add2":"https://www.facebook.com/yedei.or/","addLabel2":"פייסבוק","add3":"","addLabel3":"","email":"yedei.or@gmail.com","emailLabel":"אימייל","emailShowAddress":false,"email2":"","emailLabel2":"","emailShowAddress2":false,"email3":"","emailLabel3":"","emailShowAddress3":false,"phone":"054-491-1401","phoneLabel":"טלפון","phoneShowNumber":false,"phone2":"","phoneLabel2":"","phoneShowNumber2":false,"phone3":"","phoneLabel3":"","phoneShowNumber3":false,"phone4":"","phoneLabel4":"","phoneShowNumber4":false,"phone5":"","phoneLabel5":"","phoneShowNumber5":false,"phone6":"","phoneLabel6":"","phoneShowNumber6":false}$card797$::jsonb,
  $en797${"en":{"org":"Yedei Or","svc":"Psychotherapy, and also mind-body treatments for people who are ill or housebound. At home, at a clinic, or on Zoom.","target":"Children, youth, and adults, and also people who are ill or housebound","region":"Nationwide","founded":"2017","cost":"Psychotherapy is private. The mind-body treatments are at a symbolic cost.","notes":"Psychotherapy is with clinical social workers, psychologists, psychotherapists, and art therapists. The mind-body treatments are weekly, at home when mobility is limited. [Who qualifies](https://www.yedeior.org/patients).","phoneLabel":"Phone","emailLabel":"Email","addLabel":"Psychotherapy","addLabel2":"Facebook","web":"https://www.yedeior.org/en"}}$en797$::jsonb,
  $elig797${"age_min":null,"age_max":null,"sex":"any","location_mode":"any","regions":[],"diagnoses":[],"presenting_problems":[],"recognition":{"btl":"any","moh":"any","mod":"any","rehab_basket":"any"},"internal_notes":"08.12.2026: נבדק מול https://www.yedeior.org/ , https://www.yedeior.org/en , https://www.yedeior.org/about , https://www.yedeior.org/patients , https://www.yedeior.org/en/patients , https://www.yedeior.org/psychotherapy , https://www.yedeior.org/donations ו-https://www.yedeior.org/accessibility . השם באתר הוא ידי אור, ובאנגלית Yedei Or. בתיאור שני שירותים: פסיכותרפיה בקליניקות או בזום (טיפולי פסיכותרפיה בתפריט), וטיפולי גוף-נפש לחולים ולמרותקי בית (עמוד הבית, עלינו, ופייסבוק). אין כתובת מרפאה שפורסמה, ואין סיכה. אלפי מנשה היא מקום המגורים של המנכ״לית ורישום העמותה, לא כתובת ביקור. הטלפון 054-491-1401 מפורסם בעמוד התרומות כנייד של הדס מזור-רם, המנכ״לית. האימייל yedei.or@gmail.com בהצהרת הנגישות. מחירי הפסיכותרפיה, 250 ש״ח לעשרה הראשונים ו-300 מהאחד-עשר, לא על הכרטיס. עמוד המטופלים בעברית: ALS, CP, MS, הנטינגטון, דושן, סרטן פעיל, נכות רפואית 100% עד גיל 67, ונכות נפשית 20% ומעלה לנפגעי חרבות ברזל. העמוד באנגלית: ניוון שרירים כולל ALS ודושן ו-MS מתקדם, סרטן בכל השלבים ועד שישה חודשים אחרי הפוגה, ושיתוק מוחין. הרשימה לא על הכרטיס; הקישור הוא עמוד המטופלים. אין עמוד פסיכותרפיה באנגלית. פייסבוק https://www.facebook.com/yedei.or/ מהכפתור באתר. הוקם 2017. 08.12.2026: נוסח היומן אושר עם התוכנית."}$elig797$::jsonb,
  $ind797${"offers":["care"],"whole_org":true,"funding":[{"channel":"private","terms":""}],"referral":["self_referral"],"referral_source":"פנייה באתר, בטלפון או באימייל.","ownership":"nonprofit","app":""}$ind797$::jsonb,
  '[]'::jsonb,
  '{"he":{"web":"https://www.yedeior.org/","add":"https://www.yedeior.org/psychotherapy"},"en":{"web":"https://www.yedeior.org/en"}}'::jsonb,
  NULL
)
ON CONFLICT (card_key) DO NOTHING;

INSERT INTO site_audit_entries (entry_key, happened_at, title, description, area, card_keys, term_keys, migration)
VALUES (
  '2026-12-08-yedei-or',
  DATE '2026-12-08',
  'נוסף כרטיס לידי אור',
  'ידי אור: פסיכותרפיה, וגם טיפולי גוף-נפש לחולים ולמרותקי בית, בבית, במרפאה או בזום. הכרטיס בטיפול רגשי.',
  'cards',
  ARRAY['797|||פסיכותרפיה, וגם טיפולי גוף-נפש לחולים ולמרותקי בית. בבית, במרפאה או בזום.'],
  '{}',
  '170_yedei_or.sql'
)
ON CONFLICT (entry_key) DO NOTHING;

COMMIT;
