-- Migration 181 (20 Dec 2026)
-- Glossary terms from the Enosh webinar live in index.html (terms and TERM_EN).
-- Audit wording approved on 20.12.2026.
-- Register as [ ] in database_updates_master.sql; do not mark [x].

BEGIN;

INSERT INTO site_audit_entries (entry_key, happened_at, title, description, area, card_keys, term_keys, migration)
VALUES (
  '2026-12-20-glossary-webinar',
  DATE '2026-12-20',
  'נוספו למילון מונחים מיום העיון של אנוש',
  'נוספו למילון ידע מניסיון חיים, רצף טיפולי, מתאם טיפול, סטיגמה, אפיזודה פסיכוטית ראשונה, זכויות המטופל באשפוז, זכויות בני משפחה באשפוז, ועדה פסיכיאטרית, פסיכיאטר מחוזי, טיפול מרפאתי כפוי, ייצוג משפטי בטיפול כפוי, רכז חלופות אשפוז ותחלואה כפולה. עודכנו אשפוז בית, צוות משבר, בתים מאזנים, אשפוז כפוי, צו פסיכיאטרי ומכבי.',
  'glossary',
  '{}',
  ARRAY['lived_experience', 'care_continuum', 'care_coordinator', 'stigma', 'first_episode', 'patient_rights', 'family_hosp_rights', 'psychiatric_committee', 'district_psychiatrist', 'compulsory_outpatient', 'legal_aid_hosp', 'alternatives_coordinator', 'dual_diagnosis', 'home_hosp', 'crisis_team', 'balancing_homes', 'involuntary_hosp', 'psychiatric_order', 'maccabi'],
  '181_glossary_webinar.sql'
)
ON CONFLICT (entry_key) DO NOTHING;

COMMIT;
