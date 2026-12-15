// Prints INSERT rows for care_facilities from the directory.
// Hospitalization, day care, and hospital-alternative cards, plus rehabilitation
// and Ministry cards (and map pins) whose wording is housing.
// The list is programs and organizations, not every ward or hostel in the country.

const { load } = require('./extract_data');

function sqlStr(value, max) {
  const s = String(value || '').replace(/\s+/g, ' ').trim().slice(0, max);
  return `'${s.replace(/'/g, "''")}'`;
}

const HOUSING_BY_ORG = {
  'אנוש': 'hostel',
  'ידיד נפש': 'protected',
  'אור לנפש': 'protected',
  'חברת נתן': 'protected',
  'האגודה לבריאות הציבור': 'supportive_community',
  'עמותת גוונים': 'supportive_community',
};

function housingType(text, org) {
  if (HOUSING_BY_ORG[org]) return HOUSING_BY_ORG[org];
  if (/הוסטל/.test(text)) return 'hostel';
  if (/דיור מוגן/.test(text)) return 'protected';
  if (/קהילה תומכת/.test(text)) return 'supportive_community';
  if (/דיור עצמאי/.test(text)) return 'independent';
  return '';
}

function alternativeType(text) {
  if (/אשפוז בית/.test(text)) return 'home_hospital';
  if (/בית מאזן|בתים מאזנים/.test(text)) return 'balancing_home';
  if (/בית בטוח/.test(text)) return 'safe_house';
  if (/צוות משבר|צוותי משבר/.test(text)) return 'crisis_team';
  return '';
}

function clipPhone(raw) {
  const phone = String(raw || '').trim();
  return phone.slice(0, 80);
}

const HOUSING_RE = /דיור|הוסטל|קהילה תומכת/;

function main() {
  const { entries, ENTRY_LOCATIONS = {} } = load();
  const rows = [];
  const seen = new Set();

  const push = (row) => {
    const name = String(row.nameHe || '').replace(/\s+/g, ' ').trim();
    if (!name) return;
    const address = String(row.address || '').replace(/\s+/g, ' ').trim();
    const key = `${row.kind}|${name}|${row.directoryRow == null ? '' : row.directoryRow}|${address}`;
    if (seen.has(key)) return;
    seen.add(key);
    rows.push({ ...row, nameHe: name, address });
  };

  for (const entry of entries) {
    const cats = entry.categories || [];
    const text = `${entry.org || ''} ${entry.svc || ''} ${entry.raw.notes || ''}`;
    const phone = clipPhone(entry.raw.phone);
    const region = String(entry.raw.region || '').slice(0, 200);
    let kind = '';
    let alt = '';
    let housing = '';
    if (cats.includes('alternatives')) {
      kind = 'alternative';
      alt = alternativeType(text);
    } else if (cats.includes('day_care')) {
      kind = 'day_hospital';
    } else if (cats.includes('hospitalization')) {
      kind = 'hospital';
    } else if ((cats.includes('rehabilitation') || cats.includes('moh')) && HOUSING_RE.test(text)) {
      if (entry.org === 'משרד הבריאות') continue;
      kind = 'housing';
      housing = housingType(text, entry.org);
    }
    if (!kind) continue;
    push({
      kind,
      housingType: housing,
      alternativeType: alt,
      nameHe: entry.org,
      nameEn: '',
      region,
      address: '',
      phone,
      notes: 'מהכרטיסים באתר. אפשר לעדכן או להסתיר.',
      directoryRow: Number.isFinite(Number(entry.row)) ? Number(entry.row) : null,
    });
  }

  const byRow = new Map();
  for (const entry of entries) {
    const row = String(entry.row);
    if (!byRow.has(row)) byRow.set(row, []);
    byRow.get(row).push(entry);
  }

  for (const [row, pins] of Object.entries(ENTRY_LOCATIONS || {})) {
    if (!Array.isArray(pins)) continue;
    const related = byRow.get(String(row)) || [];
    const org = (related.find((e) => e.org) || {}).org || '';
    for (const pin of pins) {
      const label = String(pin.label || '').trim();
      const blob = `${label} ${pin.address || ''}`;
      if (!HOUSING_RE.test(blob)) continue;
      const name = label ? (org ? `${org} — ${label}` : label) : org;
      push({
        kind: 'housing',
        housingType: housingType(blob, org),
        alternativeType: '',
        nameHe: name,
        nameEn: '',
        region: '',
        address: String(pin.address || ''),
        phone: clipPhone(pin.phone),
        notes: 'מקום מהמפה באתר. אפשר לעדכן או להסתיר.',
        directoryRow: Number.isFinite(Number(row)) ? Number(row) : null,
      });
    }
  }

  const lines = rows.map((row) => {
    const dir = row.directoryRow == null ? 'NULL' : String(row.directoryRow);
    return `  (${sqlStr(row.kind, 40)}, ${sqlStr(row.housingType, 40)}, ${sqlStr(row.alternativeType, 40)}, ${sqlStr(row.nameHe, 200)}, ${sqlStr(row.nameEn, 200)}, ${sqlStr(row.region, 200)}, ${sqlStr(row.address, 300)}, ${sqlStr(row.phone, 80)}, ${sqlStr(row.notes, 2000)}, ${dir})`;
  });

  if (!lines.length) {
    process.stdout.write('-- no facilities seeded\n');
    return;
  }

  process.stdout.write(`INSERT INTO care_facilities (
  kind, housing_type, alternative_type, name_he, name_en, region, address, phone, notes, directory_row
) VALUES
${lines.join(',\n')}
ON CONFLICT (seed_key) DO NOTHING;

`);
}

main();
