-- Migration 189 (31 Dec 2026)
-- טיפול מחובר (row 807): a therapist-matching center for the religious and Haredi public.
-- Psychotherapy at the therapists' clinics or on Zoom.
-- One card, under איתור מטפלים, טיפולים → טיפול רגשי, and אוכלוסיות מיוחדות.
-- Team pages name cities only. The terms list יוסי בן יועזר 6, ירושלים as official contact, not as a clinic.
-- No published street, so no pin.
-- Audit wording approved with the plan on 31.12.2026.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

INSERT INTO directory_entries (
  entry_id, display_name, description, primary_category, category_keys, referral_codes
) VALUES (
  'טיפול_מחובר_807',
  'טיפול מחובר',
  'מרכז להתאמת מטפלים: פסיכותרפיה. בקליניקות המטפלים או בזום.',
  'therapists',
  ARRAY['therapists', 'treatments', 'populations']::text[],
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
  807,
  '807|||מרכז להתאמת מטפלים: פסיכותרפיה. בקליניקות המטפלים או בזום.',
  'טיפול_מחובר_807',
  $card807${"org":"טיפול מחובר","svc":"מרכז להתאמת מטפלים: פסיכותרפיה. בקליניקות המטפלים או בזום.","target":"ילדים, נוער ומבוגרים","region":"כל הארץ","founded":"","meeting":"both","cost":"פרטי. שיחת ייעוץ ראשונית ללא עלות. אפשר לבדוק החזר מביטוח בריאות פרטי.","specialty":"חרדה, דיכאון, משברי חיים, קשיים במערכות יחסים, טראומה, OCD, משברי זהות","approaches":"טיפול דינמי, CBT, EMDR, SEE FAR CBT, גוף-נפש, מיינדפולנס","languages":"","diseases":"","notes":"גם טיפול זוגי ומשפחתי, והדרכת הורים. שיחת התאמה, ואפשר גם לפנות ישירות למטפל מהרשימה באתר. חלק מהמטפלים דוברים אנגלית. מתחת לגיל 18 נדרשת הסכמת שני ההורים.","tags":"","whatsapp":"972557292717","whatsappLabel":"וואטסאפ","web":"https://www.yoavarielevy.co.il/","webLabel":"","web2":"","webLabel2":"","add":"","addLabel":"","add2":"","addLabel2":"","add3":"","addLabel3":"","email":"contact@yoavarielevy.co.il","emailLabel":"אימייל","emailShowAddress":false,"email2":"","emailLabel2":"","emailShowAddress2":false,"email3":"","emailLabel3":"","emailShowAddress3":false,"phone":"073-3747777","phoneLabel":"טלפון","phoneShowNumber":false,"phone2":"","phoneLabel2":"","phoneShowNumber2":false,"phone3":"","phoneLabel3":"","phoneShowNumber3":false,"phone4":"","phoneLabel4":"","phoneShowNumber4":false,"phone5":"","phoneLabel5":"","phoneShowNumber5":false,"phone6":"","phoneLabel6":"","phoneShowNumber6":false}$card807$::jsonb,
  $en807${"en":{"org":"טיפול מחובר","svc":"A therapist-matching center: psychotherapy. At the therapists' clinics or on Zoom.","target":"Children, youth, and adults","region":"Nationwide","cost":"Private. The first consultation is free. A private health-insurance reimbursement can be checked.","specialty":"Anxiety, depression, life crises, relationship difficulties, trauma, OCD, identity crises","approaches":"Dynamic therapy, CBT, EMDR, SEE FAR CBT, mind-body, mindfulness","notes":"Also couples and family therapy, and parent guidance. A matching conversation, and you can also contact a therapist from the list on the site directly. Some therapists speak English. Under age 18, both parents' consent is required.","phoneLabel":"Phone","whatsappLabel":"WhatsApp","emailLabel":"Email","web":"https://www.yoavarielevy.co.il/"}}$en807$::jsonb,
  $elig807${"age_min":null,"age_max":null,"sex":"any","location_mode":"nationwide","regions":[],"diagnoses":["חרדה","דיכאון","משברי חיים","קשיים במערכות יחסים","טראומה","OCD","משברי זהות"],"presenting_problems":["חרדה","דיכאון","משברי חיים","קשיים במערכות יחסים","טראומה","OCD","משברי זהות"],"recognition":{"btl":"any","moh":"any","mod":"any","rehab_basket":"any"},"internal_notes":"31.12.2026: נבדק מול https://www.yoavarielevy.co.il/ ועמודי הבית, אודות טיפול מחובר, הצוות, ירושלים, חיפה, טיפול אונליין, מטפלים חרדים, הדף באנגלית, טראומה, דיכאון, ייעוץ זוגי, טיפול מיני, אודות יואב אריה לוי, תקנון ופרטיות, הבלוג, ומפת העמודים. אין עמוד נגישות. השם באתר הוא טיפול מחובר. בדף האנגלי מופיע Tipul Mehubar, ובכרטיס באנגלית השם נשאר בעברית. יואב אריה לוי הוא מנהל המרכז, לא שם הכרטיס. אין שנת הקמה. פסיכותרפיה, בלי טיפול תרופתי. התאמת מטפל, ואחר כך טיפול אצל צוות המרכז. בקליניקות המטפלים ברחבי הארץ, או בזום וב-Google Meet. ילדים, נוער ומבוגרים, וגם זוגות ומשפחות. בתקנון, מתחת לגיל 18 נדרשת הסכמת שני ההורים. אזור: כל הארץ. בדפי הצוות ערים בלי רחוב. בתקנון יוסי בן יועזר 6, ירושלים, כפרטי קשר רשמיים, לא כמרפאה, ולכן בלי סיכה. פרטי, בלי סבסוד מקופות החולים. אפשר לבדוק החזר מביטוח בריאות פרטי. שיחת הייעוץ הראשונה ללא עלות. מחירי הפגישות, 350 עד 450 ש״ח, לא על הכרטיס. טלפון 073-3747777, וואטסאפ 055-7292717 (באתר 972557292717), מייל contact@yoavarielevy.co.il. מספרי הקליניקות של המטפלים באתר לא על הכרטיס. שעות, המשפט שאינו שירות חירום, שמות הצוות, ועמוד ההילינג, לא על הכרטיס. נוסח היומן אושר עם התוכנית."}$elig807$::jsonb,
  $ind807${"offers":["navigate","care"],"whole_org":true,"funding":[{"channel":"private","terms":""}],"referral":["self_referral"],"referral_source":"פנייה באתר, בטלפון, בוואטסאפ או באימייל.","ownership":"private","app":""}$ind807$::jsonb,
  '[]'::jsonb,
  '{"he":{"web":"https://www.yoavarielevy.co.il/"}}'::jsonb,
  NULL
)
ON CONFLICT (card_key) DO NOTHING;

INSERT INTO site_audit_entries (entry_key, happened_at, title, description, area, card_keys, term_keys, migration)
VALUES (
  '2026-12-31-tipul-mehubar',
  DATE '2026-12-31',
  'נוסף כרטיס לטיפול מחובר',
  'טיפול מחובר: מרכז להתאמת מטפלים לציבור הדתי והחרדי, עם פסיכותרפיה בקליניקות המטפלים או בזום. הכרטיס באיתור מטפלים, בטיפול רגשי ובאוכלוסיות מיוחדות.',
  'cards',
  ARRAY['807|||מרכז להתאמת מטפלים: פסיכותרפיה. בקליניקות המטפלים או בזום.'],
  '{}',
  '189_tipul_mehubar.sql'
)
ON CONFLICT (entry_key) DO NOTHING;

COMMIT;
