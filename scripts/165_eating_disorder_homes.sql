-- Eating-disorder balancing homes and two inpatient departments.
-- Sources read 03.12.2026. Hadarim and Sheba's adult ward are not included:
-- neither hospital publishes a page for them.

BEGIN;

INSERT INTO directory_entries (
  entry_id, display_name, description, primary_category, category_keys, referral_codes
) VALUES
  (
    'השביל_בית_מאזן_791',
    'השביל',
    'בית מאזן לנשים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.',
    'alternatives',
    ARRAY['alternatives', 'nutrition'],
    ARRAY['psychiatrist_referral', 'self_referral']
  ),
  (
    'תקווה_על_ההר_792',
    'תקווה על ההר',
    'בית מאזן לנשים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.',
    'alternatives',
    ARRAY['alternatives', 'nutrition', 'trauma'],
    ARRAY['psychiatrist_referral']
  ),
  (
    'בית_תמר_793',
    'בית תמר',
    'בית מאזן לנשים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.',
    'alternatives',
    ARRAY['alternatives', 'nutrition'],
    ARRAY['psychiatrist_referral', 'gp_referral']
  ),
  (
    'מרלן_794',
    'מרלן',
    'בית מאזן לנשים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.',
    'alternatives',
    ARRAY['alternatives', 'nutrition'],
    ARRAY['psychiatrist_referral']
  ),
  (
    'שיבא_הפרעות_אכילה_ילדים_795',
    'שיבא — ילדים ג׳',
    'מחלקה להפרעות אכילה בילדים ובנוער: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה במחלקה.',
    'hospitalization',
    ARRAY['hospitalization', 'nutrition'],
    ARRAY['psychiatrist_referral', 'gp_referral']
  ),
  (
    'מעייני_הישועה_הפרעות_אכילה_ילדים_796',
    'מעייני הישועה',
    'מחלקה להפרעות אכילה בילדים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה במחלקה.',
    'hospitalization',
    ARRAY['hospitalization', 'nutrition'],
    ARRAY['psychiatrist_referral']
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
    791,
    '791|||בית מאזן לנשים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.',
    'השביל_בית_מאזן_791',
    $pf${"org":"השביל","svc":"בית מאזן לנשים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.","target":"נשים מגיל 18","region":"חולון","founded":"","meeting":"in_person","cost":"מכבי, כללית, לאומית ומאוחדת, וגם פרטי. העלות הפרטית לא פורסמה.","specialty":"הפרעות אכילה","approaches":"","languages":"","diseases":"","notes":"חלופת אשפוז ברישיון משרד הבריאות. [טיפול היום](https://nefesh-il.org/treatment?entry=331&section=day_care) בכרטיס נפרד.","tags":"","whatsapp":"","whatsappLabel":"","web":"https://www.hashvil-kidum.co.il/","webLabel":"","web2":"","webLabel2":"","add":"","addLabel":"","add2":"","addLabel2":"","add3":"","addLabel3":"","email":"adit@kidumpro.co.il","emailLabel":"אימייל","emailShowAddress":false,"email2":"","emailLabel2":"","emailShowAddress2":false,"email3":"","emailLabel3":"","emailShowAddress3":false,"phone":"054-8689359","phoneLabel":"טלפון","phoneShowNumber":false,"phone2":"03-6172615","phoneLabel2":"הודעות","phoneShowNumber2":false,"phone3":"","phoneLabel3":"","phoneShowNumber3":false,"phone4":"","phoneLabel4":"","phoneShowNumber4":false,"phone5":"","phoneLabel5":"","phoneShowNumber5":false,"phone6":"","phoneLabel6":"","phoneShowNumber6":false}$pf$::jsonb,
    $tr${"en":{"org":"Hashvil","svc":"A balancing home for women: psychiatric follow-up, and also psychotherapy. A stay at the home.","target":"Women aged 18 and over","region":"Holon","cost":"Maccabi, Clalit, Leumit, and Meuhedet, and also private. The private fee is not published.","specialty":"Eating disorders","notes":"A hospitalization alternative licensed by the Ministry of Health. [Day treatment](https://nefesh-il.org/treatment?entry=331&section=day_care) is a separate card.","phoneLabel":"Phone","phoneLabel2":"Messages","emailLabel":"Email","siteLabels":["Holon"],"siteAddresses":["25 Tamar St, Holon"]}}$tr$::jsonb,
    $el${"age_min":18,"age_max":null,"sex":"female","location_mode":"sites","regions":[],"diagnoses":["הפרעות אכילה"],"presenting_problems":["הפרעות אכילה"],"recognition":{"btl":"any","moh":"any","mod":"any","rehab_basket":"any"},"internal_notes":"03.12.2026: hashvil-kidum.co.il (about, contact, treatment). נשים 18+, לינה, ארבע קופות וגם פרטי בלי מחיר שפורסם. מעקב פסיכיאטרי ופסיכותרפיה. טלפון 054-8689359 וקו הודעות 03-6172615. משרד קידום 03-9033150 לא על הכפתור. כתובת תמר 25 מחולון בדף הזכאות של מכבי 2047 (22.10.26). שנת 2002 היא של החברה, לא של הבית."}$el$::jsonb,
    $ind${"offers":["care"],"whole_org":false,"funding":[{"channel":"hmo","terms":""},{"channel":"private","terms":""}],"referral":["psychiatrist_referral","self_referral"],"referral_source":"","ownership":"private","app":""}$ind$::jsonb,
    '[]'::jsonb,
    '{"he":{"web":"https://www.hashvil-kidum.co.il/"}}'::jsonb,
    NULL
  ),
  (
    792,
    '792|||בית מאזן לנשים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.',
    'תקווה_על_ההר_792',
    $pf${"org":"תקווה על ההר","svc":"בית מאזן לנשים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.","target":"נשים","region":"מכמנים","founded":"","meeting":"in_person","cost":"ללא עלות לאגף השיקום ולמכון הקבע בצה״ל, ולמבוטחי כללית, מכבי ולאומית.","specialty":"הפרעות אכילה, פוסט־טראומה מורכבת","approaches":"","languages":"","diseases":"","notes":"בפיקוח משרד הבריאות. השהות בממוצע שישה עד שבעה שבועות. [גשר לתקווה](https://nefesh-il.org/treatment?entry=333&section=day_care) בכרטיס נפרד.","tags":"","whatsapp":"","whatsappLabel":"","web":"https://homeforhope.co.il/%D7%AA%D7%A7%D7%95%D7%95%D7%94-%D7%A2%D7%9C-%D7%94%D7%94%D7%A8-2/","webLabel":"","web2":"","webLabel2":"","add":"","addLabel":"","add2":"","addLabel2":"","add3":"","addLabel3":"","email":"homeforhope2@gmail.com","emailLabel":"אימייל","emailShowAddress":false,"email2":"","emailLabel2":"","emailShowAddress2":false,"email3":"","emailLabel3":"","emailShowAddress3":false,"phone":"058-6607677","phoneLabel":"הבית","phoneShowNumber":false,"phone2":"050-3983888","phoneLabel2":"משרד","phoneShowNumber2":false,"phone3":"","phoneLabel3":"","phoneShowNumber3":false,"phone4":"","phoneLabel4":"","phoneShowNumber4":false,"phone5":"","phoneLabel5":"","phoneShowNumber5":false,"phone6":"","phoneLabel6":"","phoneShowNumber6":false}$pf$::jsonb,
    $tr${"en":{"org":"Tikva al HaHar","svc":"A balancing home for women: psychiatric follow-up, and also psychotherapy. A stay at the home.","target":"Women","region":"Michmanim","cost":"Free for the Ministry of Defense rehabilitation department and for the IDF career institute, and for members of Clalit, Maccabi, and Leumit.","specialty":"Eating disorders, complex PTSD","notes":"Supervised by the Ministry of Health. The stay averages six to seven weeks. [Gesher Letikva](https://nefesh-il.org/treatment?entry=333&section=day_care) is a separate card.","phoneLabel":"The home","phoneLabel2":"Office","emailLabel":"Email","siteLabels":["Michmanim"],"siteAddresses":["25 Kaveret, Michmanim"]}}$tr$::jsonb,
    $el${"age_min":null,"age_max":null,"sex":"female","location_mode":"sites","regions":[],"diagnoses":["הפרעות אכילה","פוסט־טראומה מורכבת"],"presenting_problems":["הפרעות אכילה","פוסט־טראומה מורכבת"],"recognition":{"btl":"any","moh":"any","mod":"any","rehab_basket":"any"},"internal_notes":"03.12.2026: homeforhope.co.il/תקווה-על-ההר-2 (תמונה מיולי 2026). נשים עם הפרעת אכילה ופוסט־טראומה מורכבת. ללא עלות לאגף השיקום, כללית, מכבי, לאומית, וגם מכון הקבע בצה״ל. טלפון הבית 058-6607677 (מכבי: מכמנים, כוורת 25). טלפון המשרד 050-3983888 הוא גם של גשר לתקווה; גמלא 12 כרמיאל היא כתובת המשרד, לא של הבית. הדף הישן /תקווה-על-ההר/ הוא מלפני הפתיחה ולא בשימוש."}$el$::jsonb,
    $ind${"offers":["care"],"whole_org":false,"funding":[{"channel":"hmo","terms":""},{"channel":"mod","terms":""}],"referral":["psychiatrist_referral"],"referral_source":"","ownership":"private","app":""}$ind$::jsonb,
    '[]'::jsonb,
    '{"he":{"web":"https://homeforhope.co.il/%D7%AA%D7%A7%D7%95%D7%95%D7%94-%D7%A2%D7%9C-%D7%94%D7%94%D7%A8-2/"}}'::jsonb,
    NULL
  ),
  (
    793,
    '793|||בית מאזן לנשים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.',
    'בית_תמר_793',
    $pf${"org":"בית תמר","svc":"בית מאזן לנשים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.","target":"נשים מגיל 18","region":"אופקים","founded":"","meeting":"in_person","cost":"כללית, מאוחדת ומכבי","specialty":"הפרעות אכילה","approaches":"","languages":"","diseases":"","notes":"מותאם לציבור הדתי והחרדי. הבית מותאם ל־10 עד 12.","tags":"","whatsapp":"","whatsappLabel":"","web":"https://b-tamar.org.il/","webLabel":"","web2":"https://b-tamar.org.il/?page_id=973","webLabel2":"נוהל קבלה","add":"","addLabel":"","add2":"","addLabel2":"","add3":"","addLabel3":"","email":"office@b-tamar.org.il","emailLabel":"אימייל","emailShowAddress":false,"email2":"","emailLabel2":"","emailShowAddress2":false,"email3":"","emailLabel3":"","emailShowAddress3":false,"phone":"08-9920725","phoneLabel":"משרד","phoneShowNumber":false,"phone2":"050-4144449","phoneLabel2":"נייד","phoneShowNumber2":false,"phone3":"","phoneLabel3":"","phoneShowNumber3":false,"phone4":"","phoneLabel4":"","phoneShowNumber4":false,"phone5":"","phoneLabel5":"","phoneShowNumber5":false,"phone6":"","phoneLabel6":"","phoneShowNumber6":false}$pf$::jsonb,
    $tr${"en":{"org":"Beit Tamar","svc":"A balancing home for women: psychiatric follow-up, and also psychotherapy. A stay at the home.","target":"Women aged 18 and over","region":"Ofakim","cost":"Clalit, Meuhedet, and Maccabi","specialty":"Eating disorders","notes":"Adapted for the religious and Haredi public. The home is set up for 10 to 12.","phoneLabel":"Office","phoneLabel2":"Mobile","emailLabel":"Email","webLabel2":"Admission","siteLabels":["Ofakim"],"siteAddresses":["32 Mirvad HaKsamim St, Ofakim"]}}$tr$::jsonb,
    $el${"age_min":18,"age_max":null,"sex":"female","location_mode":"sites","regions":[],"diagnoses":["הפרעות אכילה"],"presenting_problems":["הפרעות אכילה"],"recognition":{"btl":"any","moh":"any","mod":"any","rehab_basket":"any"},"internal_notes":"03.12.2026: b-tamar.org.il ונוהל הקבלה ?page_id=973. נשים 18+, מותאם לדתי ולחרדי, 10 עד 12. טיפול תזונתי, פסיכיאטרי ופסיכותרפיה. עלות: כללית, מאוחדת ומכבי (טופס 17). טלפון 08-9920725 ואימייל office@b-tamar.org.il מהאתר. נייד 050-4144449 מרשימת מכבי לאותו בית. כתובת מרבד הקסמים 32."}$el$::jsonb,
    $ind${"offers":["care"],"whole_org":true,"funding":[{"channel":"hmo","terms":""}],"referral":["psychiatrist_referral","gp_referral"],"referral_source":"גם דיאטנית","ownership":"unspecified","app":""}$ind$::jsonb,
    '[]'::jsonb,
    '{"he":{"web":"https://b-tamar.org.il/"}}'::jsonb,
    NULL
  ),
  (
    794,
    '794|||בית מאזן לנשים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.',
    'מרלן_794',
    $pf${"org":"מרלן","svc":"בית מאזן לנשים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.","target":"נשים מגיל 18","region":"הוד השרון","founded":"","meeting":"in_person","cost":"מכבי, בטופס 17","specialty":"הפרעות אכילה","approaches":"הטיפול המאוחד להפרעות אכילה","languages":"","diseases":"","notes":"בפיקוח משרד הבריאות. הקבלה מ-BMI 16, בלי הזנה בזונדה, ולא לסכנה מיידית.","tags":"","whatsapp":"","whatsappLabel":"","web":"https://www.marlenhome.org/","webLabel":"","web2":"https://www.marlenhome.org/faq","webLabel2":"שאלות נפוצות","add":"","addLabel":"","add2":"","addLabel2":"","add3":"","addLabel3":"","email":"info@marlenhome.org","emailLabel":"אימייל","emailShowAddress":false,"email2":"","emailLabel2":"","emailShowAddress2":false,"email3":"","emailLabel3":"","emailShowAddress3":false,"phone":"054-5080183","phoneLabel":"טלפון","phoneShowNumber":false,"phone2":"","phoneLabel2":"","phoneShowNumber2":false,"phone3":"","phoneLabel3":"","phoneShowNumber3":false,"phone4":"","phoneLabel4":"","phoneShowNumber4":false,"phone5":"","phoneLabel5":"","phoneShowNumber5":false,"phone6":"","phoneLabel6":"","phoneShowNumber6":false}$pf$::jsonb,
    $tr${"en":{"org":"Marlen","svc":"A balancing home for women: psychiatric follow-up, and also psychotherapy. A stay at the home.","target":"Women aged 18 and over","region":"Hod HaSharon","cost":"Maccabi, with form 17","specialty":"Eating disorders","approaches":"The unified treatment for eating disorders","notes":"Supervised by the Ministry of Health. Admission is from a BMI of 16, without tube feeding, and not with immediate danger.","phoneLabel":"Phone","emailLabel":"Email","webLabel2":"Questions"}}$tr$::jsonb,
    $el${"age_min":18,"age_max":null,"sex":"female","location_mode":"any","regions":[],"diagnoses":["הפרעות אכילה"],"presenting_problems":["הפרעות אכילה"],"recognition":{"btl":"any","moh":"any","mod":"any","rehab_basket":"any"},"internal_notes":"03.12.2026: marlenhome.org (about, team, faq, contact). נשים מעל 18, הוד השרון, בלי רחוב שפורסם ולכן בלי סיכה. צוות עם פסיכיאטר מומחה ופסיכותרפיה. עלות: מכבי בטופס 17. הסכם כללית שצפוי לא נכתב. טלפון 054-5080183, info@marlenhome.org. מכבי מציינת office@marlenhome.org; על הכרטיס האימייל שבאתר הבית. הקבלה מ-BMI 16, בלי זונדה, לא לסכנה מיידית."}$el$::jsonb,
    $ind${"offers":["care"],"whole_org":true,"funding":[{"channel":"hmo","terms":"טופס 17"}],"referral":["psychiatrist_referral"],"referral_source":"","ownership":"unspecified","app":""}$ind$::jsonb,
    '[]'::jsonb,
    '{"he":{"web":"https://www.marlenhome.org/"}}'::jsonb,
    NULL
  ),
  (
    795,
    '795|||מחלקה להפרעות אכילה בילדים ובנוער: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה במחלקה.',
    'שיבא_הפרעות_אכילה_ילדים_795',
    $pf${"org":"שיבא — ילדים ג׳","svc":"מחלקה להפרעות אכילה בילדים ובנוער: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה במחלקה.","target":"נערות ונערים מגיל 10 עד 18","region":"תל השומר","founded":"","meeting":"in_person","cost":"","specialty":"הפרעות אכילה","approaches":"","languages":"","diseases":"","notes":"עד 21 מאושפזות. הפניה מגורם טיפולי בקהילה או ממחלקה אחרת. המחלקה בבניין הילדים, ויש בה כיתה.","tags":"","whatsapp":"","whatsappLabel":"","web":"https://eng.sheba.co.il/Pediatric-Department-C-Eating-Disorders","webLabel":"English","web2":"","webLabel2":"","add":"","addLabel":"","add2":"","addLabel2":"","add3":"","addLabel3":"","email":"Etty.Bachar@sheba.health.gov.il","emailLabel":"אימייל","emailShowAddress":false,"email2":"","emailLabel2":"","emailShowAddress2":false,"email3":"","emailLabel3":"","emailShowAddress3":false,"phone":"03-5302690","phoneLabel":"טלפון","phoneShowNumber":false,"phone2":"","phoneLabel2":"","phoneShowNumber2":false,"phone3":"","phoneLabel3":"","phoneShowNumber3":false,"phone4":"","phoneLabel4":"","phoneShowNumber4":false,"phone5":"","phoneLabel5":"","phoneShowNumber5":false,"phone6":"","phoneLabel6":"","phoneShowNumber6":false}$pf$::jsonb,
    $tr${"en":{"org":"Sheba — Pediatrics C","svc":"A department for eating disorders in children and youth: psychiatric follow-up, and also psychotherapy. A stay on the ward.","target":"Girls and boys aged 10 to 18","region":"Tel Hashomer","cost":"","specialty":"Eating disorders","notes":"Up to 21 inpatients. Referral from a community clinician or from another ward. The department is in the children's building, and it has a class.","phoneLabel":"Phone","emailLabel":"Email","webLabel":"English","siteLabels":["Tel Hashomer"],"siteAddresses":["Sheba Medical Center, Tel Hashomer"]}}$tr$::jsonb,
    $el${"age_min":10,"age_max":18,"sex":"any","location_mode":"sites","regions":[],"diagnoses":["הפרעות אכילה"],"presenting_problems":["הפרעות אכילה"],"recognition":{"btl":"any","moh":"any","mod":"any","rehab_basket":"any"},"internal_notes":"03.12.2026: eng.sheba.co.il/Pediatric-Department-C-Eating-Disorders. גיל 10 עד 18, בעיקר נערות וגם נערים, עד 21 מאושפזות. הפניה מגורם בקהילה או ממחלקה אחרת. טלפון 03-5302690, Etty.Bachar@sheba.health.gov.il. הדף לא אומר מי משלם. הסיכה היא קמפוס שיבא כמו שאר הכרטיסים, לא בניין הילדים בנפרד. מחלקת המבוגרים לא נוספה: אין דף של שיבא."}$el$::jsonb,
    $ind${"offers":["care"],"whole_org":false,"funding":[],"referral":["psychiatrist_referral","gp_referral"],"referral_source":"","ownership":"hospital","app":""}$ind$::jsonb,
    '[]'::jsonb,
    '{"en":{"web":"https://eng.sheba.co.il/Pediatric-Department-C-Eating-Disorders"}}'::jsonb,
    NULL
  ),
  (
    796,
    '796|||מחלקה להפרעות אכילה בילדים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה במחלקה.',
    'מעייני_הישועה_הפרעות_אכילה_ילדים_796',
    $pf${"org":"מעייני הישועה","svc":"מחלקה להפרעות אכילה בילדים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה במחלקה.","target":"ילדים","region":"בני ברק","founded":"","meeting":"in_person","cost":"קופת החולים, בטופס התחייבות","specialty":"הפרעות אכילה","approaches":"","languages":"","diseases":"","notes":"יש כיתה של משרד החינוך. סדר היום כולל תפילת שחרית.","tags":"","whatsapp":"","whatsappLabel":"","web":"https://mymc.co.il/wp-content/uploads/2026/01/10_-77100883.pdf","webLabel":"חוברת להורים","web2":"","webLabel2":"","add":"","addLabel":"","add2":"","addLabel2":"","add3":"","addLabel3":"","email":"","emailLabel":"","emailShowAddress":false,"email2":"","emailLabel2":"","emailShowAddress2":false,"email3":"","emailLabel3":"","emailShowAddress3":false,"phone":"073-3398126","phoneLabel":"טלפון","phoneShowNumber":false,"phone2":"","phoneLabel2":"","phoneShowNumber2":false,"phone3":"","phoneLabel3":"","phoneShowNumber3":false,"phone4":"","phoneLabel4":"","phoneShowNumber4":false,"phone5":"","phoneLabel5":"","phoneShowNumber5":false,"phone6":"","phoneLabel6":"","phoneShowNumber6":false}$pf$::jsonb,
    $tr${"en":{"org":"Mayanei Hayeshua","svc":"A department for eating disorders in children: psychiatric follow-up, and also psychotherapy. A stay on the ward.","target":"Children","region":"Bnei Brak","cost":"The health fund, with a commitment form","specialty":"Eating disorders","notes":"There is a Ministry of Education class. The day includes the morning prayer.","phoneLabel":"Phone","webLabel":"A booklet for parents","siteLabels":["Bnei Brak"],"siteAddresses":["17 HaRav Povarsky St, Bnei Brak"]}}$tr$::jsonb,
    $el${"age_min":null,"age_max":null,"sex":"any","location_mode":"sites","regions":[],"diagnoses":["הפרעות אכילה"],"presenting_problems":["הפרעות אכילה"],"recognition":{"btl":"any","moh":"any","mod":"any","rehab_basket":"any"},"internal_notes":"03.12.2026: חוברת להורים, mymc.co.il/wp-content/uploads/2026/01/10_-77100883.pdf. אשפוז מלא. טיפול פרטני אצל פסיכולוג או פסיכיאטר, משפחה וקבוצות, טיפול תרופתי אצל רופא המחלקה, כיתה של משרד החינוך, תפילת שחרית. טלפון 073-3398126. עלות מההפניה לבירור התחייבות מקופ״ח. קווי זימון התור של בית החולים לא על הכרטיס. אין טווח גילים בחוברת. הסיכה היא כתובת בית החולים שכבר בכרטיסי המרפאות, הרב פוברסקי 17. מרפאת פימ״ל בירושלים לא נכללה."}$el$::jsonb,
    $ind${"offers":["care"],"whole_org":false,"funding":[{"channel":"hmo","terms":"טופס התחייבות"}],"referral":["psychiatrist_referral"],"referral_source":"","ownership":"hospital","app":""}$ind$::jsonb,
    '[]'::jsonb,
    '{"he":{"web":"https://mymc.co.il/wp-content/uploads/2026/01/10_-77100883.pdf"}}'::jsonb,
    NULL
  )
ON CONFLICT (card_key) DO NOTHING;

INSERT INTO directory_entry_locations (row_id, entry_id, label, address, lat, lng, sort_order)
VALUES
  (791, 'השביל_בית_מאזן_791', 'חולון', 'תמר 25, חולון', 32.0056226, 34.782394, 0),
  (792, 'תקווה_על_ההר_792', 'מכמנים', 'כוורת 25, מכמנים', 32.9070249, 35.3240874, 0),
  (793, 'בית_תמר_793', 'אופקים', 'מרבד הקסמים 32, אופקים', 31.3112434, 34.6255253, 0),
  (795, 'שיבא_הפרעות_אכילה_ילדים_795', 'תל השומר', 'מרכז רפואי שיבא, תל השומר', 32.051486, 34.83906, 0),
  (796, 'מעייני_הישועה_הפרעות_אכילה_ילדים_796', 'בני ברק', 'הרב פוברסקי 17, בני ברק', 32.0847042, 34.841925, 0)
ON CONFLICT (row_id, label) DO UPDATE SET
  entry_id = EXCLUDED.entry_id,
  address = EXCLUDED.address,
  lat = EXCLUDED.lat,
  lng = EXCLUDED.lng,
  sort_order = EXCLUDED.sort_order;

UPDATE directory_card_edits
SET
  public_fields = public_fields || jsonb_build_object(
    'notes', '[הבית המאזן](https://nefesh-il.org/treatment?entry=791&section=alternatives) בכרטיס נפרד.'
  ),
  translations = jsonb_set(
    COALESCE(translations, '{"en":{}}'::jsonb),
    '{en,notes}',
    to_jsonb('[The balancing home](https://nefesh-il.org/treatment?entry=791&section=alternatives) is a separate card.'::text)
  ),
  eligibility = jsonb_set(
    COALESCE(eligibility, '{}'::jsonb),
    '{internal_notes}',
    to_jsonb(
      CASE
        WHEN COALESCE(eligibility->>'internal_notes', '') = '' THEN '03.12.2026: נוסף קישור אל הבית המאזן, כרטיס 791.'
        ELSE rtrim(eligibility->>'internal_notes') || E'\n\n' || '03.12.2026: נוסף קישור אל הבית המאזן, כרטיס 791.'
      END
    )
  ),
  public_edited_at = now()
WHERE row_id = 331;

UPDATE directory_card_edits
SET
  public_fields = public_fields || jsonb_build_object(
    'notes', 'משמרת בוקר ומשמרת ערב. במשמרת הערב יש גם קבוצה שאינה להפרעות אכילה. הפניה מפסיכיאטר. [תקווה על ההר](https://nefesh-il.org/treatment?entry=792&section=alternatives) בכרטיס נפרד.'
  ),
  translations = jsonb_set(
    COALESCE(translations, '{"en":{}}'::jsonb),
    '{en,notes}',
    to_jsonb('A morning shift and an evening shift. The evening shift also has a group that is not for eating disorders. Referral from a psychiatrist. [Tikva al HaHar](https://nefesh-il.org/treatment?entry=792&section=alternatives) is a separate card.'::text)
  ),
  eligibility = jsonb_set(
    COALESCE(eligibility, '{}'::jsonb),
    '{internal_notes}',
    to_jsonb(
      CASE
        WHEN COALESCE(eligibility->>'internal_notes', '') = '' THEN '03.12.2026: אתר תקווה על ההר מאשר שגשר לתקווה הוא מאותה קבוצה. נוסף קישור אל כרטיס 792.'
        ELSE rtrim(eligibility->>'internal_notes') || E'\n\n' || '03.12.2026: אתר תקווה על ההר מאשר שגשר לתקווה הוא מאותה קבוצה. נוסף קישור אל כרטיס 792.'
      END
    )
  ),
  public_edited_at = now()
WHERE row_id = 333;

INSERT INTO site_audit_entries (entry_key, happened_at, title, description, area, card_keys, term_keys, migration)
VALUES (
  '2026-12-03-eating-disorder-homes',
  DATE '2026-12-03',
  'נוספו בתים מאזנים ומחלקות להפרעות אכילה',
  'נוספו ארבעה בתים מאזנים להפרעות אכילה: השביל בחולון, תקווה על ההר במכמנים, בית תמר באופקים, ומרלן בהוד השרון. נוספה המחלקה להפרעות אכילה בילדים ובנוער בשיבא, והמחלקה להפרעות אכילה בילדים במעייני הישועה. בכרטיס טיפול היום של קידום השביל יש עכשיו קישור אל הבית. בכרטיס טיפול היום של גשר לתקווה יש עכשיו קישור אל הבית. תקווה על ההר גם בטראומה. הבתים בחלופות אשפוז ובטיפול תזונתי, והמחלקות באשפוז ובטיפול תזונתי.',
  'cards',
  ARRAY[
    '791|||בית מאזן לנשים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.',
    '792|||בית מאזן לנשים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.',
    '793|||בית מאזן לנשים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.',
    '794|||בית מאזן לנשים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה בבית.',
    '795|||מחלקה להפרעות אכילה בילדים ובנוער: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה במחלקה.',
    '796|||מחלקה להפרעות אכילה בילדים: מעקב פסיכיאטרי, וגם פסיכותרפיה. בשהייה במחלקה.',
    '331|||טיפול יום לנשים: טיפול פסיכיאטרי, פסיכוסוציאלי וקוגניטיבי-תפקודי. במרפאה.',
    '333|||טיפול יום: מעקב פסיכיאטרי ופסיכותרפיה. במרפאה.'
  ],
  '{}',
  '165_eating_disorder_homes.sql'
)
ON CONFLICT (entry_key) DO NOTHING;

COMMIT;
