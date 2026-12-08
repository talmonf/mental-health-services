-- Migration 171 (8 Dec 2026)
-- טיפול חכם / Tipul Chacham (row 798): a therapy-matching questionnaire and a therapist index.
-- The organization does not provide the treatment. One card, under איתור מטפלים.
-- No clinic address, so no pin. The Pardes Hanna address is the company address in the billing terms.
-- Audit wording approved on 08.12.2026.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

INSERT INTO directory_entries (
  entry_id, display_name, description, primary_category, category_keys, referral_codes
) VALUES (
  'טיפול_חכם_798',
  'טיפול חכם',
  'שאלון שמוביל להמלצה על סוג הטיפול ועל סוג המטפל שמתאים. השאלון אינו מחליף טיפול או אבחון.',
  'therapists',
  ARRAY['therapists']::text[],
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
  798,
  '798|||שאלון שמוביל להמלצה על סוג הטיפול ועל סוג המטפל שמתאים. השאלון אינו מחליף טיפול או אבחון.',
  'טיפול_חכם_798',
  $card798${"org":"טיפול חכם","svc":"שאלון שמוביל להמלצה על סוג הטיפול ועל סוג המטפל שמתאים. השאלון אינו מחליף טיפול או אבחון.","target":"מבוגרים, ילדים ונוער","region":"כל הארץ","founded":"","meeting":"","cost":"שמונה השימושים הראשונים ללא עלות, ואחר כך בתשלום.","specialty":"","approaches":"","languages":"עברית","diseases":"","notes":"השאלון אנונימי, והמטפלים במאגר עוברים אימות. השאלון לילדים ולנוער מיועד להורים. הפנייה למטפל ישירה, במרפאה או בזום.","tags":"","whatsapp":"","whatsappLabel":"","web":"https://www.mentalytics.co.il/","webLabel":"","web2":"","webLabel2":"","add":"https://www.mentalytics.co.il/therapists","addLabel":"מאגר המטפלים","add2":"https://www.mentalytics.co.il/billing-policy","addLabel2":"תקנון רכישה","add3":"","addLabel3":"","email":"admin@getmentalytics.com","emailLabel":"אימייל","emailShowAddress":false,"email2":"","emailLabel2":"","emailShowAddress2":false,"email3":"","emailLabel3":"","emailShowAddress3":false,"phone":"055-993-1403","phoneLabel":"טלפון","phoneShowNumber":false,"phone2":"","phoneLabel2":"","phoneShowNumber2":false,"phone3":"","phoneLabel3":"","phoneShowNumber3":false,"phone4":"","phoneLabel4":"","phoneShowNumber4":false,"phone5":"","phoneLabel5":"","phoneShowNumber5":false,"phone6":"","phoneLabel6":"","phoneShowNumber6":false}$card798$::jsonb,
  $en798${"en":{"org":"Tipul Chacham","svc":"English-speaking therapists in Israel, at their clinics or online. Training certificates are checked, and you contact the therapist directly.","target":"Adults, children, and teens","region":"Nationwide","cost":"The questionnaire is free, up to five times.","languages":"English, Hebrew","notes":"A questionnaire, in Hebrew for now, recommends a type of therapy and therapists who fit. The child questionnaire is for parents.","phoneLabel":"Phone","emailLabel":"Email","addLabel":"Questionnaires","addLabel2":"Purchase terms","add":"https://www.mentalytics.co.il/en#questionnaire","web":"https://www.mentalytics.co.il/en"}}$en798$::jsonb,
  $elig798${"age_min":null,"age_max":null,"sex":"any","location_mode":"any","regions":[],"diagnoses":[],"presenting_problems":[],"recognition":{"btl":"any","moh":"any","mod":"any","rehab_basket":"any"},"internal_notes":"08.12.2026: נבדק מול https://www.mentalytics.co.il/ , https://www.mentalytics.co.il/about , https://www.mentalytics.co.il/en , https://www.mentalytics.co.il/billing-policy ו-https://www.mentalytics.co.il/therapists . השם באתר בעברית הוא טיפול חכם, ובאנגלית Tipul Chacham. בכותרת האנגלית גם MENTALYTICS, ובפוטר ובתקנון הרכישה השם הוא טיפול חכם - מנטליטיקס / Mentalytics. אין שנת הקמה שפורסמה. הכתובת אשכולית 28/3, פרדס חנה מופיעה בתקנון הרכישה ככתובת החברה, לא כמרפאה, ואין סיכה. הטלפון 055-993-1403 והמייל admin@getmentalytics.com בתקנון הרכישה. המייל גם בפוטר. השאלון אנונימי. שאלון הילדים מיועד להורים. בדף הבית בעברית: 8 שימושים, ואחר כך 30 ש״ח ועוד מע״מ. בתקנון הרכישה מאוקטובר 2026: 8 השימושים הראשונים חינמיים, וכל שימוש נוסף 30 ש״ח בלי מע״מ. המחיר לא על הכרטיס. בדף האנגלי כתוב שהשאלון ללא עלות עד חמש פעמים. זה לא על הכרטיס. המטפלים עוברים אימות הכשרה. באתר האנגלי כתוב שהתעודות נבדקות, והפנייה למטפל ישירה, במרפאה או אונליין. באתר גם המצפן ליועצת ולימוד חכם למורים ולהוראה מתקנת. הם לא על הכרטיס. מנוי המטפלים, 140 ש״ח לחודש בלי מע״מ, לא על הכרטיס. בערב הניסוח בעברית נכתב מדף הבית בעברית, והניסוח באנגלית מדף https://www.mentalytics.co.il/en : מטפלים דוברי אנגלית, במרפאה או אונליין, והשאלון בעברית עד חמש פעמים ללא עלות."}$elig798$::jsonb,
  $ind798${"offers":["navigate"],"whole_org":true,"funding":[{"channel":"free","terms":""},{"channel":"private","terms":""}],"referral":["self_referral"],"referral_source":"שאלון באתר, או פנייה בטופס, בטלפון או באימייל.","ownership":"private","app":""}$ind798$::jsonb,
  '[]'::jsonb,
  '{"he":{"web":"https://www.mentalytics.co.il/","add":"https://www.mentalytics.co.il/therapists","add2":"https://www.mentalytics.co.il/billing-policy"},"en":{"web":"https://www.mentalytics.co.il/en","add":"https://www.mentalytics.co.il/en#questionnaire"}}'::jsonb,
  NULL
)
ON CONFLICT (card_key) DO NOTHING;

INSERT INTO site_audit_entries (entry_key, happened_at, title, description, area, card_keys, term_keys, migration)
VALUES (
  '2026-12-08-tipul-chacham',
  DATE '2026-12-08',
  'נוסף כרטיס לטיפול חכם',
  'טיפול חכם: שאלון שמוביל להמלצה על סוג הטיפול ועל סוג המטפל שמתאים. השאלון אינו מחליף טיפול או אבחון. הכרטיס באיתור מטפלים.',
  'cards',
  ARRAY['798|||שאלון שמוביל להמלצה על סוג הטיפול ועל סוג המטפל שמתאים. השאלון אינו מחליף טיפול או אבחון.'],
  '{}',
  '171_tipul_chacham.sql'
)
ON CONFLICT (entry_key) DO NOTHING;

COMMIT;
