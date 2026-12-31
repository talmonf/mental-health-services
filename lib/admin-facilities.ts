import type { VercelRequest, VercelResponse } from '@vercel/node';
import type { Client } from 'pg';
import { getAuthFromRequest, originAllowed, parseJsonBody, sessionAndPasswordStillValid } from './auth';
import {
  ALTERNATIVE_TYPES,
  FACILITY_KINDS,
  HOUSING_TYPES,
  isOneOf,
  isUuid,
} from './care';
import { pgClient } from './db';
import { userIsAdmin } from './users';

function clip(value: unknown, max: number): string {
  return typeof value === 'string' ? value.trim().slice(0, max) : '';
}

function json(res: VercelResponse, status: number, body: Record<string, unknown>) {
  return res.status(status).json(body);
}

async function attachSuggestions(client: Client, facilityId: string, suggestionIds: string[]) {
  if (!suggestionIds.length) return 0;
  const { rows } = await client.query(
    `UPDATE care_facility_suggestions
        SET status = 'attached', facility_id = $1
      WHERE id = ANY($2::uuid[]) AND status = 'open'
      RETURNING target_table, target_id`,
    [facilityId, suggestionIds]
  );
  for (const row of rows) {
    const table = String(row.target_table);
    const target = String(row.target_id);
    if (table === 'care_hospitalizations') {
      await client.query(
        `UPDATE care_hospitalizations SET facility_id = $1, free_name = '', updated_at = now() WHERE id = $2`,
        [facilityId, target]
      );
    } else if (table === 'care_housing_stays') {
      await client.query(
        `UPDATE care_housing_stays SET facility_id = $1, free_name = '', updated_at = now() WHERE id = $2`,
        [facilityId, target]
      );
    } else if (table === 'care_basket_services') {
      await client.query(
        `UPDATE care_basket_services SET facility_id = $1, free_name = '', updated_at = now() WHERE id = $2`,
        [facilityId, target]
      );
    }
  }
  return rows.length;
}

function readFacility(body: Record<string, unknown>) {
  const kind = isOneOf(body.kind, FACILITY_KINDS) ? body.kind : null;
  const nameHe = clip(body.nameHe, 200);
  if (!kind || !nameHe) return null;
  const housingType = isOneOf(body.housingType, HOUSING_TYPES) ? body.housingType : '';
  const alternativeType = isOneOf(body.alternativeType, ALTERNATIVE_TYPES) ? body.alternativeType : '';
  const directoryRow =
    body.directoryRow === null || body.directoryRow === '' || body.directoryRow === undefined
      ? null
      : Number.isInteger(Number(body.directoryRow))
        ? Number(body.directoryRow)
        : null;
  const suggestionIds = Array.isArray(body.suggestionIds)
    ? body.suggestionIds.filter((id): id is string => isUuid(id))
    : [];
  return {
    kind,
    nameHe,
    nameEn: clip(body.nameEn, 200),
    housingType: kind === 'housing' ? housingType : '',
    alternativeType: kind === 'alternative' ? alternativeType : '',
    region: clip(body.region, 200),
    address: clip(body.address, 300),
    phone: clip(body.phone, 80),
    notes: clip(body.notes, 2000),
    directoryRow,
    active: body.active !== false,
    suggestionIds,
  };
}

export async function handleAdminFacilities(req: VercelRequest, res: VercelResponse) {
  if (req.method !== 'GET' && !originAllowed(req)) return json(res, 403, { error: 'Forbidden' });
  if (!process.env.DATABASE_URL) return json(res, 500, { error: 'Server misconfiguration' });
  const user = await getAuthFromRequest(req);
  if (!user) return json(res, 401, { error: 'Unauthorized' });
  const client = pgClient();
  try {
    await client.connect();
    if (!(await sessionAndPasswordStillValid(client, user))) return json(res, 401, { error: 'Unauthorized' });
    if (!(await userIsAdmin(client, user.id))) return json(res, 403, { error: 'Forbidden' });

    if (req.method === 'GET') {
      const facilities = await client.query(
        `SELECT id::text, kind, housing_type, alternative_type, name_he, name_en, region, address, phone, notes,
                directory_row, active
           FROM care_facilities
          ORDER BY active DESC, kind, name_he`
      );
      const suggestions = await client.query(
        `SELECT s.id::text, s.context, s.free_text, s.created_at, u.email
           FROM care_facility_suggestions s
           LEFT JOIN users u ON u.id = s.user_id
          WHERE s.status = 'open'
          ORDER BY s.created_at DESC`
      );
      return json(res, 200, {
        facilities: facilities.rows.map((r) => ({
          id: r.id,
          kind: r.kind,
          housingType: r.housing_type || '',
          alternativeType: r.alternative_type || '',
          nameHe: r.name_he,
          nameEn: r.name_en || '',
          region: r.region || '',
          address: r.address || '',
          phone: r.phone || '',
          notes: r.notes || '',
          directoryRow: r.directory_row,
          active: Boolean(r.active),
        })),
        suggestions: suggestions.rows.map((r) => ({
          id: r.id,
          context: r.context,
          freeText: r.free_text,
          createdAt: r.created_at,
          askerEmail: r.email || '',
        })),
      });
    }

    const body = parseJsonBody(req);
    if (!body) return json(res, 400, { error: 'Invalid JSON' });

    if (req.method === 'POST' && body.dismiss === true) {
      const id = isUuid(body.id) ? body.id : '';
      if (!id) return json(res, 400, { error: 'Invalid item' });
      await client.query(
        `UPDATE care_facility_suggestions SET status = 'dismissed' WHERE id = $1 AND status = 'open'`,
        [id]
      );
      return json(res, 200, { ok: true });
    }

    const parsed = readFacility(body);
    if (!parsed) return json(res, 400, { error: 'חסרים סוג או שם' });

    if (req.method === 'POST') {
      const inserted = await client.query(
        `INSERT INTO care_facilities
           (kind, housing_type, alternative_type, name_he, name_en, region, address, phone, notes, directory_row, active)
         VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11)
         RETURNING id::text`,
        [
          parsed.kind,
          parsed.housingType,
          parsed.alternativeType,
          parsed.nameHe,
          parsed.nameEn,
          parsed.region,
          parsed.address,
          parsed.phone,
          parsed.notes,
          parsed.directoryRow,
          parsed.active,
        ]
      );
      const id = String(inserted.rows[0].id);
      const attached = await attachSuggestions(client, id, parsed.suggestionIds);
      return json(res, 201, { id, attached });
    }

    if (req.method === 'PATCH') {
      const id = isUuid(body.id) ? body.id : '';
      if (!id) return json(res, 400, { error: 'Invalid item' });
      const updated = await client.query(
        `UPDATE care_facilities SET
           kind = $2, housing_type = $3, alternative_type = $4, name_he = $5, name_en = $6,
           region = $7, address = $8, phone = $9, notes = $10, directory_row = $11, active = $12, updated_at = now()
         WHERE id = $1
         RETURNING id::text`,
        [
          id,
          parsed.kind,
          parsed.housingType,
          parsed.alternativeType,
          parsed.nameHe,
          parsed.nameEn,
          parsed.region,
          parsed.address,
          parsed.phone,
          parsed.notes,
          parsed.directoryRow,
          parsed.active,
        ]
      );
      if (!updated.rows[0]) return json(res, 404, { error: 'Not found' });
      const attached = await attachSuggestions(client, id, parsed.suggestionIds);
      return json(res, 200, { id, attached });
    }

    return json(res, 405, { error: 'Method not allowed' });
  } catch (err) {
    const code = err && typeof err === 'object' && 'code' in err ? String((err as { code?: string }).code) : '';
    if (code === '42P01') return json(res, 500, { error: 'הטבלה עדיין לא הותקנה. הריצו את סקריפט 169.' });
    if (code === '23505') return json(res, 400, { error: 'מקום עם אותו שם וכתובת כבר קיים' });
    console.error('admin facilities error', err);
    return json(res, 500, { error: 'הבקשה נכשלה' });
  } finally {
    await client.end().catch(() => {});
  }
}
