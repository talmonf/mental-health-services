-- Migration 182 (20 Dec 2026)
-- Cards 800-805 from the Enosh webinar, and live wording for related existing cards.
-- Existing catalog copy in index.html is left as the fallback.
-- Row 43 already omits Maccabi. Row 291 already describes a first psychotic episode.
-- Audit wording approved on 20.12.2026.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

INSERT INTO directory_entries (
  entry_id, display_name, description, primary_category, category_keys, referral_codes
) VALUES
  (
    'אנוש_בתים_מאזנים_800',
    'אנוש, בתים מאזנים',
    'בית מאזן: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.',
    'alternatives',
    ARRAY['alternatives', 'youth']::text[],
    ARRAY['psychiatrist_referral']::text[]
  ),
  (
    'בית_האקליפטוס_801',
    'בית האקליפטוס',
    'בית מאזן למבוגרים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.',
    'alternatives',
    ARRAY['alternatives']::text[],
    ARRAY['psychiatrist_referral']::text[]
  ),
  (
    'נובולוג_מדיקל_802',
    'נובולוג מדיקל',
    'אשפוז בית פסיכיאטרי, וגם צוות משבר: אבחון וטיפול תרופתי, וגם פסיכותרפיה. בבית.',
    'alternatives',
    ARRAY['alternatives']::text[],
    ARRAY['psychiatrist_referral', 'gp_referral']::text[]
  ),
  (
    'הסיוע_המשפטי_803',
    'הסיוע המשפטי',
    'ייצוג משפטי חינם באשפוז כפוי ובטיפול מרפאתי כפוי. בוועדה הפסיכיאטרית או בערעור.',
    'rights',
    ARRAY['rights']::text[],
    ARRAY['self_referral']::text[]
  ),
  (
    'דו_שיח_804',
    'דו-שיח',
    'הכשרה לזכאי סל שיקום לספר את סיפור ההתמודדות, והרצאות לקבוצות. במפגש.',
    'rehabilitation',
    ARRAY['rehabilitation']::text[],
    ARRAY['rehab_basket_committee', 'self_referral']::text[]
  ),
  (
    'r_u_ok_805',
    'R U OK',
    'תוכנית שמעודדת לשאול אם מישהו בסדר, להקשיב, ולשמור על קשר. באתר.',
    'rehabilitation',
    ARRAY['rehabilitation']::text[],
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
) VALUES
  (
    800,
    '800|||בית מאזן: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.',
    'אנוש_בתים_מאזנים_800',
    $card800${"org":"אנוש, בתים מאזנים","svc":"בית מאזן: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.","target":"מבוגרים, ונוער בבתים הייעודיים","region":"רחובות, ירושלים, באר שבע, כפר חסידים, נתיבות","founded":"","meeting":"in_person","cost":"קופת החולים או משרד הביטחון, לפי הבית, בכפוף לאישור","specialty":"","approaches":"","languages":"","diseases":"","notes":"גומא לגברים ברחובות, מגיל 18. גומא לנשים בירושלים, מגיל 18. גומא לנשים בבאר שבע, מגיל 18: לאומית, והסכמים עם קופות אחרות ומשרד הביטחון בתהליך. בית שחר ברחובות, לנכי צה״ל וכוחות הביטחון עם פוסט־טראומה, במימון משרד הביטחון. בית נווה בכפר חסידים, גיל 14–18. בית ניצנים בנתיבות, גיל 12–18, למבוטחי כללית. הפניה מפסיכיאטר, ואחר כך בדיקת התאמה במרכז המידע. גומא אינו מקבל שימוש פעיל בחומרים, הפרעת אכילה, או פסיכוזה פעילה שדורשת השגחה צמודה.","tags":"","whatsapp":"","whatsappLabel":"","web":"https://www.enosh.org.il/%D7%91%D7%99%D7%AA-%D7%9E%D7%90%D7%96%D7%9F/","webLabel":"","web2":"","webLabel2":"","add":"","addLabel":"","add2":"","addLabel2":"","add3":"","addLabel3":"","email":"info@enosh.org.il","emailLabel":"אימייל","emailShowAddress":false,"email2":"","emailLabel2":"","emailShowAddress2":false,"email3":"","emailLabel3":"","emailShowAddress3":false,"phone":"*5873","phoneLabel":"מרכז מידע","phoneShowNumber":false,"phone2":"074-7556155","phoneLabel2":"מרכז מידע","phoneShowNumber2":false,"phone3":"","phoneLabel3":"","phoneShowNumber3":false,"phone4":"","phoneLabel4":"","phoneShowNumber4":false,"phone5":"","phoneLabel5":"","phoneShowNumber5":false,"phone6":"","phoneLabel6":"","phoneShowNumber6":false}$card800$::jsonb,
    $en800${"en":{"org":"Enosh, balancing homes","svc":"A balancing home: psychiatric follow-up, and also psychotherapy. A stay at the home.","target":"Adults, and youth in the dedicated homes","region":"Rehovot, Jerusalem, Be'er Sheva, Kfar Hasidim, Netivot","cost":"The health fund or the Ministry of Defense, depending on the home, subject to approval","notes":"Gome for men in Rehovot, from age 18. Gome for women in Jerusalem, from age 18. Gome for women in Be'er Sheva, from age 18: Leumit, and agreements with other funds and the Ministry of Defense in process. Beit Shahar in Rehovot, for disabled IDF and security-forces veterans with PTSD, funded by the Ministry of Defense. Beit Nave in Kfar Hasidim, ages 14–18. Beit Nitzanim in Netivot, ages 12–18, for Clalit members. Referral from a psychiatrist, then a suitability check at the information center. Gome does not admit active substance use, an eating disorder, or active psychosis that needs constant supervision.","phoneLabel":"Information center","phoneLabel2":"Information center","emailLabel":"Email","siteLabels":["Rehovot","Jerusalem","Be'er Sheva"],"siteAddresses":["44 HaGalil St, Rehovot","28 Arthur Hantke St, Jerusalem","30 Shoshana Damari St, Be'er Sheva"]}}$en800$::jsonb,
    $elig800${"age_min":12,"age_max":null,"sex":"any","location_mode":"sites","regions":[],"diagnoses":[],"presenting_problems":[],"recognition":{"btl":"any","moh":"any","mod":"any","rehab_basket":"any"},"internal_notes":"20.12.2026: נבדק מול https://www.enosh.org.il/בית-מאזן/ ודפי הבתים, ומול רשימת מכבי 2047 (22.10.26). שישה בתים על כרטיס אחד. גומא גברים רחובות 18+, ארבע קופות ומשרד הביטחון. גומא נשים ירושלים 18+, ארבע קופות ומשרד הביטחון. גומא נשים באר שבע: דף אנוש כותב לאומית, והסכמים עם יתר הקופות ומשרד הביטחון בתהליך. רשימת מכבי עדיין כוללת את הבית. בית שחר: נכי צה״ל וכוחות הביטחון עם פוסט־טראומה, משרד הביטחון. בית נווה 14–18. בית ניצנים 12–18, כללית. סיכות רק איפה שפורסמה רחוב: הגליל 44 רחובות; ארתור הנטקה 28 ירושלים (מכבי כתבה הנקה); שושנה דמארי 30 באר שבע, נקודה ברמת רחוב. בית שחר, בית נווה ובית ניצנים בלי רחוב שפורסם, בלי סיכה. טלפונים *5873 ו-074-7556155, מייל info@enosh.org.il."}$elig800$::jsonb,
    $ind800${"offers":["care"],"whole_org":false,"funding":[{"channel":"hmo","terms":""},{"channel":"mod","terms":""}],"referral":["psychiatrist_referral"],"referral_source":"הפניה מפסיכיאטר, ואחר כך בדיקת התאמה במרכז המידע.","ownership":"nonprofit","app":""}$ind800$::jsonb,
    '[{"label":"רחובות","address":"הגליל 44, רחובות","lat":31.8731332,"lng":34.8189383,"phone":"","email":"","note":"","sort_order":0},{"label":"ירושלים","address":"ארתור הנטקה 28, ירושלים","lat":31.7689695,"lng":35.1753894,"phone":"","email":"","note":"","sort_order":1},{"label":"באר שבע","address":"שושנה דמארי 30, באר שבע","lat":31.2746877,"lng":34.7526848,"phone":"","email":"","note":"","sort_order":2}]'::jsonb,
    '{"he":{"web":"https://www.enosh.org.il/%D7%91%D7%99%D7%AA-%D7%9E%D7%90%D7%96%D7%9F/"}}'::jsonb,
    NULL
  ),
  (
    801,
    '801|||בית מאזן למבוגרים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.',
    'בית_האקליפטוס_801',
    $card801${"org":"בית האקליפטוס","svc":"בית מאזן למבוגרים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.","target":"מבוגרים בגילאי 18–70","region":"יבנה","founded":"","meeting":"in_person","cost":"מכבי, כללית ומשרד הביטחון, בכפוף לאישור","specialty":"","approaches":"PE, SEE FAR CBT, SE, מציאות מדומה","languages":"","diseases":"","notes":"של איזונפש. הפניה מפסיכיאטר. [עוגנים](https://nefesh-il.org/treatment?entry=330&section=day_care) ו[קרני השמש](https://nefesh-il.org/treatment?entry=337&section=day_care) בכרטיסים נפרדים.","tags":"","whatsapp":"","whatsappLabel":"","web":"https://izunefesh.com/%D7%91%D7%99%D7%AA-%D7%94%D7%90%D7%A7%D7%9C%D7%99%D7%A4%D7%98%D7%95%D7%A1-%D7%99%D7%91%D7%A0%D7%94/","webLabel":"","web2":"","webLabel2":"","add":"","addLabel":"","add2":"","addLabel2":"","add3":"","addLabel3":"","email":"office@izunefesh.com","emailLabel":"אימייל","emailShowAddress":false,"email2":"","emailLabel2":"","emailShowAddress2":false,"email3":"","emailLabel3":"","emailShowAddress3":false,"phone":"08-9574666","phoneLabel":"טלפון","phoneShowNumber":false,"phone2":"","phoneLabel2":"","phoneShowNumber2":false,"phone3":"","phoneLabel3":"","phoneShowNumber3":false,"phone4":"","phoneLabel4":"","phoneShowNumber4":false,"phone5":"","phoneLabel5":"","phoneShowNumber5":false,"phone6":"","phoneLabel6":"","phoneShowNumber6":false}$card801$::jsonb,
    $en801${"en":{"org":"Beit HaEucalyptus","svc":"A balancing home for adults: psychiatric follow-up, and also psychotherapy. A stay at the home.","target":"Adults aged 18–70","region":"Yavne","cost":"Maccabi, Clalit, and the Ministry of Defense, subject to approval","approaches":"PE, SEE FAR CBT, SE, virtual reality","notes":"Run by Izunefesh. Referral from a psychiatrist. [Oganim](https://nefesh-il.org/treatment?entry=330&section=day_care) and [Karnei HaShemesh](https://nefesh-il.org/treatment?entry=337&section=day_care) are separate cards.","phoneLabel":"Phone","emailLabel":"Email","siteLabels":["Yavne"],"siteAddresses":["23 HaEucalyptus St, Yavne"]}}$en801$::jsonb,
    $elig801${"age_min":18,"age_max":70,"sex":"any","location_mode":"sites","regions":[],"diagnoses":[],"presenting_problems":[],"recognition":{"btl":"any","moh":"any","mod":"any","rehab_basket":"any"},"internal_notes":"20.12.2026: נבדק מול https://izunefesh.com/בית-האקליפטוס-יבנה/ ומול רשימת מכבי 2047. גיל 18–70. מימון מכבי, כללית ומשרד הביטחון, בכפוף לאישור. הפניה מפסיכיאטר. גישות PE, SEE FAR CBT, SE ומציאות מדומה. כתובת מכבי: האקליפטוס 23 ב׳, יבנה. הסיכה ברמת רחוב. טלפון 08-9574666 ומייל office@izunefesh.com כמו בכרטיסי איזונפש האחרים. וואטסאפ 051-5566074 מרשימת מכבי לא על הכפתור."}$elig801$::jsonb,
    $ind801${"offers":["care"],"whole_org":false,"funding":[{"channel":"hmo","terms":""},{"channel":"mod","terms":""}],"referral":["psychiatrist_referral"],"referral_source":"הפניה מפסיכיאטר.","ownership":"private","app":""}$ind801$::jsonb,
    '[{"label":"יבנה","address":"האקליפטוס 23, יבנה","lat":31.8793664,"lng":34.7436301,"phone":"","email":"","note":"","sort_order":0}]'::jsonb,
    '{"he":{"web":"https://izunefesh.com/%D7%91%D7%99%D7%AA-%D7%94%D7%90%D7%A7%D7%9C%D7%99%D7%A4%D7%98%D7%95%D7%A1-%D7%99%D7%91%D7%A0%D7%94/"}}'::jsonb,
    NULL
  ),
  (
    802,
    '802|||אשפוז בית פסיכיאטרי, וגם צוות משבר: אבחון וטיפול תרופתי, וגם פסיכותרפיה. בבית.',
    'נובולוג_מדיקל_802',
    $card802${"org":"נובולוג מדיקל","svc":"אשפוז בית פסיכיאטרי, וגם צוות משבר: אבחון וטיפול תרופתי, וגם פסיכותרפיה. בבית.","target":"בני 18 ומעלה","region":"כל הארץ","founded":"","meeting":"both","cost":"מכבי","specialty":"","approaches":"","languages":"","diseases":"","notes":"באשפוז בית נדרשת הפניה מפסיכיאטר, ומלווה בגיר. בצוות משבר ההפניה מרופא משפחה, מפסיכיאטר, מפסיכותרפיסט או מפסיכולוג. האינטייק בבית. [צבר רפואה](https://nefesh-il.org/treatment?entry=48&section=alternatives) הוא הספק הנוסף של מכבי לאשפוז בית.","tags":"","whatsapp":"","whatsappLabel":"","web":"https://novologmedical.co.il/psychiatric-hospitalization/","webLabel":"","web2":"https://www.maccabi4u.co.il/eligibilites/59624/","webLabel2":"אשפוז בית במכבי","add":"https://www.maccabi4u.co.il/eligibilites/67659/","addLabel":"צוות משבר במכבי","add2":"","addLabel2":"","add3":"","addLabel3":"","email":"","emailLabel":"","emailShowAddress":false,"email2":"","emailLabel2":"","emailShowAddress2":false,"email3":"","emailLabel3":"","emailShowAddress3":false,"phone":"04-8201277","phoneLabel":"טלפון","phoneShowNumber":false,"phone2":"","phoneLabel2":"","phoneShowNumber2":false,"phone3":"","phoneLabel3":"","phoneShowNumber3":false,"phone4":"","phoneLabel4":"","phoneShowNumber4":false,"phone5":"","phoneLabel5":"","phoneShowNumber5":false,"phone6":"","phoneLabel6":"","phoneShowNumber6":false}$card802$::jsonb,
    $en802${"en":{"org":"Novolog Medical","svc":"Psychiatric home hospitalization, and also a crisis team: assessment and medication, and also psychotherapy. At home.","target":"People aged 18 and over","region":"Nationwide","cost":"Maccabi","notes":"Home hospitalization needs a psychiatrist's referral, and an adult companion. Crisis-team referral is from a family doctor, a psychiatrist, a psychotherapist, or a psychologist. The intake is at home. [Sabar Medicine](https://nefesh-il.org/treatment?entry=48&section=alternatives) is Maccabi's other home-hospitalization provider.","phoneLabel":"Phone","webLabel2":"Home hospitalization at Maccabi","addLabel":"Crisis team at Maccabi"}}$en802$::jsonb,
    $elig802${"age_min":18,"age_max":null,"sex":"any","location_mode":"any","regions":[],"diagnoses":[],"presenting_problems":[],"recognition":{"btl":"any","moh":"any","mod":"any","rehab_basket":"any"},"internal_notes":"20.12.2026: נבדק מול https://novologmedical.co.il/psychiatric-hospitalization/ , מכבי 59624 (15.6.26) ומכבי 67659 (29.7.26). אשפוז בית: הפניה מפסיכיאטר, מלווה בגיר, גיל 18+. צוות משבר: הפניה מרופא משפחה, פסיכיאטר, פסיכותרפיסט או פסיכולוג; אינטייק בבית, המשך מקוון או פרונטלי. הטלפון על הכפתור הוא 04-8201277 שמכבי מפרסמת לשירות. באתר נובולוג מופיעים 077-9912499 ו-077-9912438, וכתובת צלע ההר 1 מודיעין. אלה לא על הכפתור. מייל מכבי לאשפוז בית: office@novomedical.co.il (בדף גם nivimedical). מייל צוות משבר: psychiatric@novologmedical.co.il. אין סיכה: השירות בבית."}$elig802$::jsonb,
    $ind802${"offers":["care"],"whole_org":false,"funding":[{"channel":"hmo","terms":"full"}],"referral":["psychiatrist_referral","gp_referral"],"referral_source":"אשפוז בית: הפניה מפסיכיאטר. צוות משבר: הפניה מרופא משפחה, מפסיכיאטר, מפסיכותרפיסט או מפסיכולוג.","ownership":"private","app":""}$ind802$::jsonb,
    '[]'::jsonb,
    '{"he":{"web":"https://novologmedical.co.il/psychiatric-hospitalization/","web2":"https://www.maccabi4u.co.il/eligibilites/59624/","add":"https://www.maccabi4u.co.il/eligibilites/67659/"}}'::jsonb,
    NULL
  ),
  (
    803,
    '803|||ייצוג משפטי חינם באשפוז כפוי ובטיפול מרפאתי כפוי. בוועדה הפסיכיאטרית או בערעור.',
    'הסיוע_המשפטי_803',
    $card803${"org":"הסיוע המשפטי","svc":"ייצוג משפטי חינם באשפוז כפוי ובטיפול מרפאתי כפוי. בוועדה הפסיכיאטרית או בערעור.","target":"מי שמאושפז בכפייה, או בטיפול מרפאתי כפוי","region":"כל הארץ","founded":"","meeting":"","cost":"ללא עלות, בלי מבחן הכנסה","specialty":"","approaches":"","languages":"","diseases":"","notes":"בית החולים או המרפאה מוסרים טופס על הזכות. אפשר גם עורך דין פרטי, על חשבון המטופל.","tags":"","whatsapp":"","whatsappLabel":"","web":"https://www.gov.il/he/service/legal_aid_application","webLabel":"","web2":"https://www.kolzchut.org.il/he/%D7%99%D7%99%D7%A6%D7%95%D7%92_%D7%9E%D7%A9%D7%A4%D7%98%D7%99_%D7%91%D7%98%D7%99%D7%A4%D7%95%D7%9C_%D7%9B%D7%A4%D7%95%D7%99","webLabel2":"כל זכות","add":"","addLabel":"","add2":"","addLabel2":"","add3":"","addLabel3":"","email":"","emailLabel":"","emailShowAddress":false,"email2":"","emailLabel2":"","emailShowAddress2":false,"email3":"","emailLabel3":"","emailShowAddress3":false,"phone":"*6405","phoneLabel":"מוקד","phoneShowNumber":false,"phone2":"","phoneLabel2":"","phoneShowNumber2":false,"phone3":"","phoneLabel3":"","phoneShowNumber3":false,"phone4":"","phoneLabel4":"","phoneShowNumber4":false,"phone5":"","phoneLabel5":"","phoneShowNumber5":false,"phone6":"","phoneLabel6":"","phoneShowNumber6":false}$card803$::jsonb,
    $en803${"en":{"org":"Legal Aid","svc":"Free legal representation in involuntary hospitalization and in compulsory outpatient treatment. At the psychiatric committee or on appeal.","target":"Someone in involuntary hospitalization, or in compulsory outpatient treatment","region":"Nationwide","cost":"At no cost, with no income test","notes":"The hospital or the clinic gives a form about the right. A private lawyer is also possible, at the person's own expense.","phoneLabel":"Hotline","webLabel2":"Kol Zchut"}}$en803$::jsonb,
    $elig803${"age_min":null,"age_max":null,"sex":"any","location_mode":"any","regions":[],"diagnoses":[],"presenting_problems":[],"recognition":{"btl":"any","moh":"any","mod":"any","rehab_basket":"any"},"internal_notes":"20.12.2026: נבדק מול https://www.gov.il/he/service/legal_aid_application וכל זכות, ייצוג משפטי בטיפול כפוי. ייצוג חינם באשפוז כפוי ובטיפול מרפאתי כפוי, בלי מבחן הכנסה. מוקד *6405. כשזה צו בית משפט, הייצוג יכול להיות מהסניגוריה הציבורית. זה לא על הכרטיס."}$elig803$::jsonb,
    $ind803${"offers":["claim"],"whole_org":false,"funding":[{"channel":"free","terms":""}],"referral":["self_referral"],"referral_source":"הטופס נמסר בבית החולים או במרפאה, או פנייה למוקד.","ownership":"unspecified","app":""}$ind803$::jsonb,
    '[]'::jsonb,
    '{"he":{"web":"https://www.gov.il/he/service/legal_aid_application","web2":"https://www.kolzchut.org.il/he/%D7%99%D7%99%D7%A6%D7%95%D7%92_%D7%9E%D7%A9%D7%A4%D7%98%D7%99_%D7%91%D7%98%D7%99%D7%A4%D7%95%D7%9C_%D7%9B%D7%A4%D7%95%D7%99"}}'::jsonb,
    NULL
  ),
  (
    804,
    '804|||הכשרה לזכאי סל שיקום לספר את סיפור ההתמודדות, והרצאות לקבוצות. במפגש.',
    'דו_שיח_804',
    $card804${"org":"דו-שיח","svc":"הכשרה לזכאי סל שיקום לספר את סיפור ההתמודדות, והרצאות לקבוצות. במפגש.","target":"זכאי סל שיקום, וקבוצות שמזמינות הרצאה","region":"כל הארץ","founded":"","meeting":"in_person","cost":"ההרצאה בתשלום למרצה","specialty":"","approaches":"","languages":"","diseases":"","notes":"של אנוש. ההכשרה מעבדת את הסיפור ומתאימה אותו לקהל.","tags":"","whatsapp":"","whatsappLabel":"","web":"https://www.enosh.org.il/%D7%93%D7%95-%D7%A9%D7%99%D7%97/","webLabel":"","web2":"","webLabel2":"","add":"","addLabel":"","add2":"","addLabel2":"","add3":"","addLabel3":"","email":"info@enosh.org.il","emailLabel":"אימייל","emailShowAddress":false,"email2":"","emailLabel2":"","emailShowAddress2":false,"email3":"","emailLabel3":"","emailShowAddress3":false,"phone":"*5873","phoneLabel":"מרכז מידע","phoneShowNumber":false,"phone2":"074-7556155","phoneLabel2":"מרכז מידע","phoneShowNumber2":false,"phone3":"","phoneLabel3":"","phoneShowNumber3":false,"phone4":"","phoneLabel4":"","phoneShowNumber4":false,"phone5":"","phoneLabel5":"","phoneShowNumber5":false,"phone6":"","phoneLabel6":"","phoneShowNumber6":false}$card804$::jsonb,
    $en804${"en":{"org":"Du-siach","svc":"Training for rehabilitation-basket recipients to tell their story, and talks for groups. In a meeting.","target":"Rehabilitation-basket recipients, and groups that invite a talk","region":"Nationwide","cost":"The talk is paid to the speaker","notes":"Run by Enosh. The training works through the story and adapts it to the audience.","phoneLabel":"Information center","phoneLabel2":"Information center","emailLabel":"Email"}}$en804$::jsonb,
    $elig804${"age_min":null,"age_max":null,"sex":"any","location_mode":"any","regions":[],"diagnoses":[],"presenting_problems":[],"recognition":{"btl":"any","moh":"any","mod":"any","rehab_basket":"yes"},"internal_notes":"20.12.2026: נבדק מול https://www.enosh.org.il/דו-שיח/ . ההכשרה לזכאי סל שיקום. ההרצאות בתשלום למרצה, בכל מקום בארץ. להזמנה: 074-7556155 ו-info@enosh.org.il. *5873 גם על כרטיסי אנוש האחרים. אין סיכה."}$elig804$::jsonb,
    $ind804${"offers":["community"],"whole_org":false,"funding":[{"channel":"private","terms":""}],"referral":["rehab_basket_committee","self_referral"],"referral_source":"פנייה למרכז המידע של אנוש.","ownership":"nonprofit","app":""}$ind804$::jsonb,
    '[]'::jsonb,
    '{"he":{"web":"https://www.enosh.org.il/%D7%93%D7%95-%D7%A9%D7%99%D7%97/"}}'::jsonb,
    NULL
  ),
  (
    805,
    '805|||תוכנית שמעודדת לשאול אם מישהו בסדר, להקשיב, ולשמור על קשר. באתר.',
    'r_u_ok_805',
    $card805${"org":"R U OK","svc":"תוכנית שמעודדת לשאול אם מישהו בסדר, להקשיב, ולשמור על קשר. באתר.","target":"","region":"כל הארץ","founded":"","meeting":"","cost":"ללא עלות","specialty":"","approaches":"","languages":"","diseases":"","notes":"מופעלת בישראל על ידי אנוש. הכלים באתר.","tags":"","whatsapp":"","whatsappLabel":"","web":"https://ruok.org.il/","webLabel":"","web2":"https://ruok.org.il/english/","webLabel2":"English","add":"","addLabel":"","add2":"","addLabel2":"","add3":"","addLabel3":"","email":"info@enosh.org.il","emailLabel":"אימייל","emailShowAddress":false,"email2":"","emailLabel2":"","emailShowAddress2":false,"email3":"","emailLabel3":"","emailShowAddress3":false,"phone":"074-7556155","phoneLabel":"טלפון","phoneShowNumber":false,"phone2":"","phoneLabel2":"","phoneShowNumber2":false,"phone3":"","phoneLabel3":"","phoneShowNumber3":false,"phone4":"","phoneLabel4":"","phoneShowNumber4":false,"phone5":"","phoneLabel5":"","phoneShowNumber5":false,"phone6":"","phoneLabel6":"","phoneShowNumber6":false}$card805$::jsonb,
    $en805${"en":{"org":"R U OK","svc":"A program that encourages asking whether someone is OK, listening, and staying in touch. On the site.","region":"Nationwide","cost":"At no cost","notes":"Run in Israel by Enosh. The tools are on the site.","phoneLabel":"Phone","emailLabel":"Email","web":"https://ruok.org.il/english/","webLabel2":"English"}}$en805$::jsonb,
    $elig805${"age_min":null,"age_max":null,"sex":"any","location_mode":"any","regions":[],"diagnoses":[],"presenting_problems":[],"recognition":{"btl":"any","moh":"any","mod":"any","rehab_basket":"any"},"internal_notes":"20.12.2026: נבדק מול https://ruok.org.il/ , עמוד צרו קשר, ועמוד מצאו עזרה. תוכנית שיחה, לא קו חירום. מופעלת בישראל על ידי אנוש. צור קשר: 074-7556155 ו-info@enosh.org.il. *5873 מופיע בעמודי העזרה כמרכז מידע שאינו קו חירום, ולא על כפתור הכרטיס. אין סיכה."}$elig805$::jsonb,
    $ind805${"offers":["info"],"whole_org":false,"funding":[{"channel":"free","terms":""}],"referral":["self_referral"],"referral_source":"הכלים באתר.","ownership":"nonprofit","app":""}$ind805$::jsonb,
    '[]'::jsonb,
    '{"he":{"web":"https://ruok.org.il/","web2":"https://ruok.org.il/english/"},"en":{"web":"https://ruok.org.il/english/"}}'::jsonb,
    NULL
  )
ON CONFLICT (card_key) DO NOTHING;

INSERT INTO directory_entry_locations (row_id, entry_id, label, address, lat, lng, sort_order)
SELECT c.row_id, c.entry_id, v.label, v.address, v.lat, v.lng, v.sort_order
FROM directory_card_edits c
JOIN (
  VALUES
    (800, 'רחובות', 'הגליל 44, רחובות', 31.8731332::float8, 34.8189383::float8, 0),
    (800, 'ירושלים', 'ארתור הנטקה 28, ירושלים', 31.7689695::float8, 35.1753894::float8, 1),
    (800, 'באר שבע', 'שושנה דמארי 30, באר שבע', 31.2746877::float8, 34.7526848::float8, 2),
    (801, 'יבנה', 'האקליפטוס 23, יבנה', 31.8793664::float8, 34.7436301::float8, 0)
) AS v(row_id, label, address, lat, lng, sort_order)
  ON v.row_id = c.row_id
WHERE c.card_key IN (
  '800|||בית מאזן: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.',
  '801|||בית מאזן למבוגרים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.'
)
ON CONFLICT (row_id, label) DO UPDATE SET
  entry_id = EXCLUDED.entry_id,
  address = EXCLUDED.address,
  lat = EXCLUDED.lat,
  lng = EXCLUDED.lng,
  sort_order = EXCLUDED.sort_order;

UPDATE directory_card_edits
SET
  public_fields = public_fields || jsonb_build_object(
    'notes', 'מילם, למשפחות, בכרטיס נפרד. [הבתים המאזנים](https://nefesh-il.org/treatment?entry=800&section=alternatives), [דו-שיח](https://nefesh-il.org/treatment?entry=804&section=rehabilitation) ו[R U OK](https://nefesh-il.org/treatment?entry=805&section=rehabilitation) בכרטיסים נפרדים.'
  ),
  translations = jsonb_set(
    COALESCE(translations, '{"en":{}}'::jsonb),
    '{en,notes}',
    to_jsonb('Milam, for families, is a separate card. The [balancing homes](https://nefesh-il.org/treatment?entry=800&section=alternatives), [Du-siach](https://nefesh-il.org/treatment?entry=804&section=rehabilitation), and [R U OK](https://nefesh-il.org/treatment?entry=805&section=rehabilitation) are separate cards.'::text)
  ),
  eligibility = jsonb_set(
    COALESCE(eligibility, '{}'::jsonb),
    '{internal_notes}',
    to_jsonb(
      CASE
        WHEN COALESCE(eligibility->>'internal_notes', '') = '' THEN '20.12.2026: נוספו קישורים לכרטיסים 800, 804 ו-805.'
        ELSE rtrim(eligibility->>'internal_notes') || E'\n\n' || '20.12.2026: נוספו קישורים לכרטיסים 800, 804 ו-805.'
      END
    )
  ),
  public_edited_at = now()
WHERE row_id = 6;

UPDATE directory_card_edits
SET
  public_fields = public_fields || jsonb_build_object(
    'notes', 'הצוות זמין בכל שעה. לא למי שזקוק להשגחה בכל שעה, ולא למי שמסרב לטיפול התרופתי. המשרד במחשב 3, נתניה. [נובולוג מדיקל](https://nefesh-il.org/treatment?entry=802&section=alternatives) הוא הספק הנוסף של מכבי לאשפוז בית.'
  ),
  translations = jsonb_set(
    COALESCE(translations, '{"en":{}}'::jsonb),
    '{en,notes}',
    to_jsonb('The team is available at every hour. Not for someone who needs supervision at every hour, and not for someone who refuses medication. The office is at 3 Mahshev, Netanya. [Novolog Medical](https://nefesh-il.org/treatment?entry=802&section=alternatives) is Maccabi''s other home-hospitalization provider.'::text)
  ),
  eligibility = jsonb_set(
    COALESCE(eligibility, '{}'::jsonb),
    '{internal_notes}',
    to_jsonb(
      CASE
        WHEN COALESCE(eligibility->>'internal_notes', '') = '' THEN '20.12.2026: נוסף שנובולוג הוא הספק הנוסף של מכבי, כרטיס 802.'
        ELSE rtrim(eligibility->>'internal_notes') || E'\n\n' || '20.12.2026: נוסף שנובולוג הוא הספק הנוסף של מכבי, כרטיס 802.'
      END
    )
  ),
  public_edited_at = now()
WHERE row_id = 48;

UPDATE directory_card_edits
SET
  public_fields = public_fields || jsonb_build_object(
    'notes', 'השהות בין חודש לחודשיים. יש בתים לנוער, למבוגרים, להפרעות אכילה, לתחלואה כפולה ולפוסט־טראומה, וגם בתים לנשים, לגברים, לחברה הערבית ולציבור החרדי. לא לכל בית יש הסדר עם כל קופה.'
  ),
  translations = jsonb_set(
    COALESCE(translations, '{"en":{}}'::jsonb),
    '{en,notes}',
    to_jsonb('The stay is between one and two months. There are homes for youth, adults, eating disorders, dual diagnosis, and PTSD, and also homes for women, men, Arab society, and the Haredi public. Not every home has an arrangement with every fund.'::text)
  ),
  eligibility = jsonb_set(
    COALESCE(eligibility, '{}'::jsonb),
    '{internal_notes}',
    to_jsonb(
      CASE
        WHEN COALESCE(eligibility->>'internal_notes', '') = '' THEN '20.12.2026: נוספו בתים לתחלואה כפולה.'
        ELSE rtrim(eligibility->>'internal_notes') || E'\n\n' || '20.12.2026: נוספו בתים לתחלואה כפולה.'
      END
    )
  ),
  public_edited_at = now()
WHERE row_id = 53;

UPDATE directory_card_edits
SET
  public_fields = public_fields || jsonb_build_object(
    'notes', 'כשלושה חודשים, חמישה ימים בשבוע. נדרש מכתב מפסיכיאטר. [בית האקליפטוס](https://nefesh-il.org/treatment?entry=801&section=alternatives) בכרטיס נפרד.'
  ),
  translations = jsonb_set(
    COALESCE(translations, '{"en":{}}'::jsonb),
    '{en,notes}',
    to_jsonb('About three months, five days a week. A letter from a psychiatrist is required. [Beit HaEucalyptus](https://nefesh-il.org/treatment?entry=801&section=alternatives) is a separate card.'::text)
  ),
  eligibility = jsonb_set(
    COALESCE(eligibility, '{}'::jsonb),
    '{internal_notes}',
    to_jsonb(
      CASE
        WHEN COALESCE(eligibility->>'internal_notes', '') = '' THEN '20.12.2026: נוסף קישור לבית האקליפטוס, כרטיס 801.'
        ELSE rtrim(eligibility->>'internal_notes') || E'\n\n' || '20.12.2026: נוסף קישור לבית האקליפטוס, כרטיס 801.'
      END
    )
  ),
  public_edited_at = now()
WHERE row_id = 330;

UPDATE directory_card_edits
SET
  public_fields = public_fields || jsonb_build_object(
    'notes', 'כשלושה חודשים. לימודים עם מורי משרד החינוך, והדרכת הורים. [בית האקליפטוס](https://nefesh-il.org/treatment?entry=801&section=alternatives) בכרטיס נפרד.'
  ),
  translations = jsonb_set(
    COALESCE(translations, '{"en":{}}'::jsonb),
    '{en,notes}',
    to_jsonb('About three months. Schooling with Ministry of Education teachers, and parent guidance. [Beit HaEucalyptus](https://nefesh-il.org/treatment?entry=801&section=alternatives) is a separate card.'::text)
  ),
  eligibility = jsonb_set(
    COALESCE(eligibility, '{}'::jsonb),
    '{internal_notes}',
    to_jsonb(
      CASE
        WHEN COALESCE(eligibility->>'internal_notes', '') = '' THEN '20.12.2026: נוסף קישור לבית האקליפטוס, כרטיס 801.'
        ELSE rtrim(eligibility->>'internal_notes') || E'\n\n' || '20.12.2026: נוסף קישור לבית האקליפטוס, כרטיס 801.'
      END
    )
  ),
  public_edited_at = now()
WHERE row_id = 337;

UPDATE directory_card_edits
SET
  card_key = '646|||טיפול מרפאתי כפוי: אבחון וטיפול תרופתי. במרפאה.',
  public_fields = public_fields || jsonb_build_object(
    'svc', 'טיפול מרפאתי כפוי: אבחון וטיפול תרופתי. במרפאה.',
    'meeting', 'in_person',
    'notes', 'לפי הוראה של פסיכיאטר מחוזי או של בית משפט. [טיפול מרפאתי כפוי](https://nefesh-il.org/glossary?term=compulsory_outpatient).',
    'phoneLabel', 'טלפון',
    'phoneShowNumber', false
  ),
  translations = jsonb_set(
    jsonb_set(
      COALESCE(translations, '{"en":{}}'::jsonb),
      '{en,svc}',
      to_jsonb('Compulsory outpatient treatment: assessment and medication. At the clinic.'::text)
    ),
    '{en,notes}',
    to_jsonb('Under an order of a district psychiatrist or of a court. [Compulsory outpatient treatment](https://nefesh-il.org/glossary?term=compulsory_outpatient&lang=en).'::text)
  ),
  eligibility = jsonb_set(
    COALESCE(eligibility, '{}'::jsonb),
    '{internal_notes}',
    to_jsonb(
      CASE
        WHEN COALESCE(eligibility->>'internal_notes', '') = '' THEN '20.12.2026: הכרטיס נכתב מחדש כטיפול מרפאתי כפוי. הסיכה ברמת גן נשארה. phoneShowNumber כובה.'
        ELSE rtrim(eligibility->>'internal_notes') || E'\n\n' || '20.12.2026: הכרטיס נכתב מחדש כטיפול מרפאתי כפוי. הסיכה ברמת גן נשארה. phoneShowNumber כובה.'
      END
    )
  ),
  public_edited_at = now()
WHERE row_id = 646;

UPDATE directory_entries
SET description = 'טיפול מרפאתי כפוי: אבחון וטיפול תרופתי. במרפאה.'
WHERE entry_id = 'מרפאת_טיפול_מרפאתי_כפוי_646';

UPDATE directory_card_edits
SET
  public_fields = public_fields || jsonb_build_object(
    'notes', 'עד 3 חודשים, עד 12 אנשים, באישור הרופא המחוזי. לא מתאים לאובדנות פעילה, לפסיכוזה פעילה או לשימוש בחומרים. בתים ייעודיים: בית שחר ברחובות ובית יהב בבאר שבע. בית שחר מתואר גם ב[כרטיס הבתים של אנוש](https://nefesh-il.org/treatment?entry=800&section=alternatives). בתים מאזנים ובית בטוח בכרטיסים נפרדים.'
  ),
  translations = jsonb_set(
    COALESCE(translations, '{"en":{}}'::jsonb),
    '{en,notes}',
    to_jsonb('Up to 3 months, up to 12 people, with the district physician''s approval. Not suitable for active suicidality, active psychosis, or substance use. Dedicated homes: Beit Shahar in Rehovot and Beit Yahav in Be''er Sheva. Beit Shahar is also described on the [Enosh homes card](https://nefesh-il.org/treatment?entry=800&section=alternatives). Balancing homes and the safe house are on separate cards.'::text)
  ),
  eligibility = jsonb_set(
    COALESCE(eligibility, '{}'::jsonb),
    '{internal_notes}',
    to_jsonb(
      CASE
        WHEN COALESCE(eligibility->>'internal_notes', '') = '' THEN '20.12.2026: נוסף שבית שחר מתואר גם בכרטיס 800.'
        ELSE rtrim(eligibility->>'internal_notes') || E'\n\n' || '20.12.2026: נוסף שבית שחר מתואר גם בכרטיס 800.'
      END
    )
  ),
  public_edited_at = now()
WHERE row_id = 762;

INSERT INTO site_audit_entries (entry_key, happened_at, title, description, area, card_keys, term_keys, migration)
VALUES (
  '2026-12-20-webinar-cards',
  DATE '2026-12-20',
  'נוספו כרטיסים לבתים מאזנים של אנוש, לבית האקליפטוס, לנובולוג, לסיוע המשפטי, לדו-שיח ול-R U OK',
  'נוספו כרטיסים לבתים המאזנים של אנוש, לבית האקליפטוס, לנובולוג מדיקל, לסיוע המשפטי, לדו-שיח ול-R U OK. עודכנו הכרטיסים של אנוש, צבר רפואה, רשימת הבתים המאזנים של משרד הבריאות, עוגנים, קרני השמש, מרפאת הטיפול המרפאתי הכפוי, והבתים המאזנים של אגף השיקום.',
  'cards',
  ARRAY[
    '800|||בית מאזן: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.',
    '801|||בית מאזן למבוגרים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.',
    '802|||אשפוז בית פסיכיאטרי, וגם צוות משבר: אבחון וטיפול תרופתי, וגם פסיכותרפיה. בבית.',
    '803|||ייצוג משפטי חינם באשפוז כפוי ובטיפול מרפאתי כפוי. בוועדה הפסיכיאטרית או בערעור.',
    '804|||הכשרה לזכאי סל שיקום לספר את סיפור ההתמודדות, והרצאות לקבוצות. במפגש.',
    '805|||תוכנית שמעודדת לשאול אם מישהו בסדר, להקשיב, ולשמור על קשר. באתר.',
    '6|||שיקום בקהילה לזכאי סל שיקום: דיור, תעסוקה וחברה. במרכז או בקהילה.',
    '48|||אשפוז בית פסיכיאטרי: אבחון וטיפול תרופתי, וגם ליווי רגשי. בבית.',
    '53|||רשימת בתים מאזנים, חלופה לאשפוז פסיכיאטרי. באתר.',
    '330|||טיפול יום למבוגרים: מעקב פסיכיאטרי ופסיכותרפיה. במרפאה.',
    '337|||טיפול יום לנוער: ליווי פסיכיאטרי וטיפול רגשי, פרטני וקבוצתי. במרפאה.',
    '646|||טיפול מרפאתי כפוי: אבחון וטיפול תרופתי. במרפאה.',
    '762|||שהות קצרה בבית מאזן, כדי למנוע אשפוז. בשהייה בבית.'
  ],
  '{}',
  '182_webinar_cards.sql'
)
ON CONFLICT (entry_key) DO NOTHING;

COMMIT;
