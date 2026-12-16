import type { VercelRequest, VercelResponse } from '@vercel/node';
import type { Client } from 'pg';
import type { JwtUser } from './auth';
import { getCareShareFromRequest, parseJsonBody } from './auth';
import {
  ALTERNATIVE_TYPES,
  BASKET_SERVICE_STATUSES,
  BASKET_SERVICE_TYPES,
  CLAIM_KINDS,
  canAddToSection,
  canMutateRow,
  canReadSection,
  clip,
  DISABILITY_BODIES,
  FACILITY_KINDS,
  HOUSING_TYPES,
  isOneOf,
  isUuid,
  isoDate,
  isoTs,
  openShareWriter,
  resolveFileAccess,
  RIGHTS_STATUSES,
  STAY_KINDS,
  viewerId,
  writeAudit,
  type CareActor,
  type CareSection,
} from './care';
import { enqueueFacilitySuggestionEmails, processOutbox } from './email';

type Body = Record<string, unknown>;

function q(req: VercelRequest, key: string): string {
  const raw = req.query[key];
  return typeof raw === 'string' ? raw : Array.isArray(raw) ? raw[0] || '' : '';
}

function jsonError(res: VercelResponse, status: number, error: string) {
  return res.status(status).json({ error });
}

function fileIdFrom(req: VercelRequest, body: Body | null): string | null {
  const id = q(req, 'fileId') || (body && typeof body.fileId === 'string' ? body.fileId : '');
  return isUuid(id) ? id : null;
}

function itemIdFrom(req: VercelRequest, body: Body | null): string | null {
  const id = q(req, 'id') || (body && typeof body.id === 'string' ? body.id : '');
  return isUuid(id) ? id : null;
}

export function normPlaceName(value: string): string {
  return value.replace(/\s+/g, ' ').trim().toLowerCase();
}

function text(body: Body, key: string, max: number): string | undefined {
  if (typeof body[key] !== 'string') return undefined;
  return clip(body[key].trim(), max);
}

function dateField(body: Body, key: string): string | null | undefined {
  if (body[key] === undefined) return undefined;
  if (body[key] === null || body[key] === '') return null;
  return isoDate(body[key]);
}

function uuidList(raw: unknown): string[] | null {
  if (!Array.isArray(raw)) return null;
  const out: string[] = [];
  for (const item of raw) {
    if (!isUuid(item)) return null;
    if (!out.includes(item)) out.push(item);
  }
  return out;
}

function fileMismatch(err: unknown): boolean {
  const code = err && typeof err === 'object' && 'code' in err ? String((err as { code?: string }).code) : '';
  return code === '23514' || code === '23503';
}

async function actorFor(
  req: VercelRequest,
  res: VercelResponse,
  client: Client,
  jwtUser: JwtUser,
  body: Body | null,
  section: CareSection,
  write: boolean
): Promise<CareActor | null> {
  const fileId = fileIdFrom(req, body);
  if (!fileId) {
    jsonError(res, 400, 'fileId is required');
    return null;
  }
  const shareToken = q(req, 't');
  const actor = shareToken
    ? await openShareWriter(client, shareToken, (await getCareShareFromRequest(req))?.id || null, fileId)
    : await resolveFileAccess(client, { jwtUser, fileId });
  if (!actor || !canReadSection(actor, section)) {
    jsonError(res, 403, 'Forbidden');
    return null;
  }
  if (write && !canAddToSection(actor, section)) {
    jsonError(res, 403, 'Forbidden');
    return null;
  }
  return actor;
}

async function facilityAllowed(client: Client, id: string | null, kinds: readonly string[]): Promise<boolean> {
  if (!id) return true;
  const { rows } = await client.query(`SELECT kind FROM care_facilities WHERE id = $1 AND active = true`, [id]);
  return Boolean(rows[0] && kinds.includes(String(rows[0].kind)));
}

async function syncSuggestion(
  client: Client,
  actor: CareActor,
  askerEmail: string,
  opts: {
    context: 'hospitalization' | 'housing' | 'basket';
    freeName: string;
    facilityId: string | null;
    targetTable: string;
    targetId: string;
  }
) {
  if (opts.facilityId || !opts.freeName.trim()) {
    await client.query(
      `UPDATE care_facility_suggestions SET status = 'dismissed' WHERE target_id = $1 AND status = 'open'`,
      [opts.targetId]
    );
    return;
  }
  const text = opts.freeName.trim();
  const open = await client.query(
    `SELECT free_text FROM care_facility_suggestions WHERE target_id = $1 AND status = 'open'`,
    [opts.targetId]
  );
  if (open.rows.length === 1 && normPlaceName(String(open.rows[0].free_text)) === normPlaceName(text)) return;
  if (open.rows.length) {
    await client.query(
      `UPDATE care_facility_suggestions SET status = 'dismissed' WHERE target_id = $1 AND status = 'open'`,
      [opts.targetId]
    );
  }
  const inserted = await client.query(
    `INSERT INTO care_facility_suggestions (file_id, user_id, context, free_text, target_table, target_id)
     VALUES ($1,$2,$3,$4,$5,$6) RETURNING id::text`,
    [actor.fileId, actor.actorUserId, opts.context, text, opts.targetTable, opts.targetId]
  );
  try {
    await enqueueFacilitySuggestionEmails(client, {
      suggestionId: String(inserted.rows[0].id),
      askerEmail,
      freeText: text,
      context: opts.context,
    });
    await processOutbox(client, 10, { kind: 'facility_suggestion' });
  } catch (err) {
    console.error('facility suggestion email failed', err);
  }
}

async function replaceJunction(
  client: Client,
  table: 'care_hospitalization_contacts' | 'care_housing_contacts',
  parentCol: 'hospitalization_id' | 'housing_stay_id',
  parentId: string,
  contactIds: string[]
) {
  await client.query(`DELETE FROM ${table} WHERE ${parentCol} = $1`, [parentId]);
  if (!contactIds.length) return;
  await client.query(
    `INSERT INTO ${table} (${parentCol}, contact_id)
     SELECT $1, x FROM unnest($2::uuid[]) AS x`,
    [parentId, contactIds]
  );
}

function placeName(row: Record<string, unknown>): string {
  const facility = String(row.facility_name || '').trim();
  return facility || String(row.free_name || '').trim();
}

function rowMine(row: Record<string, unknown>, jwtUserId: string, isOwner: boolean) {
  return {
    id: String(row.id),
    createdByUserId: row.created_by_user_id ? String(row.created_by_user_id) : null,
    createdAt: isoTs(row.created_at),
    updatedAt: isoTs(row.updated_at),
    mine: isOwner || row.created_by_user_id === jwtUserId || row.created_by_link_id === jwtUserId,
  };
}

type DocRow = {
  id: string;
  originalFilename: string;
  byteSize: number;
  docRole: string;
  createdAt: string | null;
  mine: boolean;
};

function mapDoc(row: Record<string, unknown>, jwtUserId: string, isOwner: boolean): DocRow {
  return {
    id: String(row.id),
    originalFilename: String(row.original_filename || ''),
    byteSize: Number(row.byte_size) || 0,
    docRole: String(row.doc_role || ''),
    createdAt: isoTs(row.created_at),
    mine: isOwner || row.created_by_user_id === jwtUserId || row.created_by_link_id === jwtUserId,
  };
}

async function docsByParent(
  client: Client,
  column: 'hospitalization_id' | 'housing_stay_id' | 'disability_id' | 'basket_id' | 'claim_id',
  ids: string[],
  jwtUserId: string,
  isOwner: boolean
): Promise<Map<string, DocRow[]>> {
  const grouped = new Map<string, DocRow[]>();
  if (!ids.length) return grouped;
  const { rows } = await client.query(
    `SELECT id::text, ${column}::text AS parent_id, original_filename, byte_size, doc_role, created_by_user_id::text, created_by_link_id::text, created_at
       FROM care_documents WHERE ${column} = ANY($1::uuid[]) ORDER BY created_at DESC`,
    [ids]
  );
  for (const row of rows) {
    const parent = String(row.parent_id);
    const list = grouped.get(parent) || [];
    list.push(mapDoc(row, jwtUserId, isOwner));
    grouped.set(parent, list);
  }
  return grouped;
}

async function contactsByParent(
  client: Client,
  table: 'care_hospitalization_contacts' | 'care_housing_contacts',
  parentCol: 'hospitalization_id' | 'housing_stay_id',
  ids: string[]
): Promise<Map<string, { id: string; name: string }[]>> {
  const grouped = new Map<string, { id: string; name: string }[]>();
  if (!ids.length) return grouped;
  const { rows } = await client.query(
    `SELECT j.${parentCol}::text AS parent_id, c.id::text, c.name
       FROM ${table} j
       JOIN care_contacts c ON c.id = j.contact_id
      WHERE j.${parentCol} = ANY($1::uuid[])
      ORDER BY c.name`,
    [ids]
  );
  for (const row of rows) {
    const parent = String(row.parent_id);
    const list = grouped.get(parent) || [];
    list.push({ id: String(row.id), name: String(row.name || '') });
    grouped.set(parent, list);
  }
  return grouped;
}

export async function handleFacilities(req: VercelRequest, res: VercelResponse, client: Client, jwtUser: JwtUser) {
  if (req.method !== 'GET') return jsonError(res, 405, 'Method not allowed');
  const fileId = fileIdFrom(req, {});
  if (!fileId) return jsonError(res, 400, 'fileId is required');
  const shareToken = q(req, 't');
  const actor = shareToken
    ? await openShareWriter(client, shareToken, (await getCareShareFromRequest(req))?.id || null, fileId)
    : await resolveFileAccess(client, { jwtUser, fileId });
  if (!actor) return jsonError(res, 403, 'Forbidden');
  const kind = q(req, 'kind');
  const params: unknown[] = [];
  let where = 'active = true';
  if (kind) {
    if (!isOneOf(kind, FACILITY_KINDS)) return jsonError(res, 400, 'Invalid item');
    params.push(kind);
    where += ` AND kind = $${params.length}`;
  }
  const { rows } = await client.query(
    `SELECT id::text, kind, housing_type, alternative_type, name_he, name_en, region, address, phone
       FROM care_facilities WHERE ${where}
      ORDER BY kind, housing_type, name_he`,
    params
  );
  return res.status(200).json({
    items: rows.map((r) => ({
      id: String(r.id),
      kind: r.kind,
      housingType: r.housing_type || '',
      alternativeType: r.alternative_type || '',
      nameHe: r.name_he,
      nameEn: r.name_en || '',
      region: r.region || '',
      address: r.address || '',
      phone: r.phone || '',
    })),
  });
}

const HOSP_SELECT = `
  h.id::text, h.facility_id::text, h.free_name, h.stay_kind, h.alternative_type,
  h.started_on, h.ended_on, h.notes, h.created_by_user_id::text, h.created_by_link_id::text, h.created_at, h.updated_at,
  f.name_he AS facility_name
`;

function mapHospitalization(
  row: Record<string, unknown>,
  jwtUserId: string,
  isOwner: boolean,
  contacts: { id: string; name: string }[],
  documents: DocRow[]
) {
  return {
    ...rowMine(row, jwtUserId, isOwner),
    facilityId: row.facility_id ? String(row.facility_id) : null,
    freeName: row.free_name || '',
    placeName: placeName(row),
    stayKind: row.stay_kind,
    alternativeType: row.alternative_type || '',
    startedOn: isoDate(row.started_on),
    endedOn: isoDate(row.ended_on),
    notes: row.notes || '',
    contacts,
    documents,
  };
}

async function listHospitalizations(client: Client, fileId: string, jwtUserId: string, isOwner: boolean) {
  const { rows } = await client.query(
    `SELECT ${HOSP_SELECT}
       FROM care_hospitalizations h
       LEFT JOIN care_facilities f ON f.id = h.facility_id
      WHERE h.file_id = $1
      ORDER BY h.started_on DESC, h.created_at DESC`,
    [fileId]
  );
  const ids = rows.map((r) => String(r.id));
  const contacts = await contactsByParent(client, 'care_hospitalization_contacts', 'hospitalization_id', ids);
  const documents = await docsByParent(client, 'hospitalization_id', ids, jwtUserId, isOwner);
  return rows.map((r) =>
    mapHospitalization(r, jwtUserId, isOwner, contacts.get(String(r.id)) || [], documents.get(String(r.id)) || [])
  );
}

export async function handleHospitalizations(
  req: VercelRequest,
  res: VercelResponse,
  client: Client,
  jwtUser: JwtUser
) {
  const body = req.method === 'GET' ? {} : parseJsonBody(req);
  if (req.method !== 'GET' && !body) return jsonError(res, 400, 'Invalid JSON');
  const write = req.method === 'POST';
  const actor = await actorFor(req, res, client, jwtUser, body, 'hospitalizations', write);
  if (!actor) return null;
  const owner = actor.actorKind === 'owner';

  if (req.method === 'GET') {
    await writeAudit(client, actor, 'view', 'hospitalizations', null);
    return res.status(200).json({ items: await listHospitalizations(client, actor.fileId, viewerId(actor), owner) });
  }

  const id = itemIdFrom(req, body);
  if (req.method === 'DELETE') {
    if (!id) return jsonError(res, 400, 'id is required');
    const existing = await client.query(
      `SELECT created_by_user_id::text, created_by_link_id::text FROM care_hospitalizations WHERE id = $1 AND file_id = $2`,
      [id, actor.fileId]
    );
    if (!existing.rows[0]) return jsonError(res, 404, 'Not found');
    if (!canMutateRow(actor, existing.rows[0].created_by_user_id, existing.rows[0].created_by_link_id)) return jsonError(res, 403, 'Forbidden');
    await client.query(`DELETE FROM care_facility_suggestions WHERE target_id = $1`, [id]);
    await client.query(`DELETE FROM care_hospitalizations WHERE id = $1`, [id]);
    await writeAudit(client, actor, 'delete', 'hospitalizations', id);
    return res.status(200).json({ ok: true });
  }

  if (req.method !== 'POST' && req.method !== 'PATCH') return jsonError(res, 405, 'Method not allowed');
  const stayKind = isOneOf(body!.stayKind, STAY_KINDS) ? body!.stayKind : null;
  const alternativeType = isOneOf(body!.alternativeType, ALTERNATIVE_TYPES)
    ? body!.alternativeType
    : body!.alternativeType === '' || body!.alternativeType == null
      ? ''
      : null;
  const facilityId = body!.facilityId === null || body!.facilityId === '' ? null : isUuid(body!.facilityId) ? body!.facilityId : undefined;
  const freeName = text(body!, 'freeName', 200);
  const startedOn = dateField(body!, 'startedOn');
  const endedOn = dateField(body!, 'endedOn');
  const notes = text(body!, 'notes', 2000);
  const contactIds = uuidList(body!.contactIds);
  if (!stayKind || alternativeType === null || facilityId === undefined || startedOn === undefined || startedOn === null) {
    return jsonError(res, 400, 'Invalid item');
  }
  if (stayKind === 'alternative' && !alternativeType) return jsonError(res, 400, 'Invalid item');
  if (stayKind !== 'alternative' && alternativeType) return jsonError(res, 400, 'Invalid item');
  if (!facilityId && !(freeName && freeName.trim())) return jsonError(res, 400, 'Invalid item');
  if (!(await facilityAllowed(client, facilityId, ['hospital', 'day_hospital', 'alternative']))) {
    return jsonError(res, 400, 'Invalid item');
  }
  if (contactIds === null) return jsonError(res, 400, 'Invalid item');

  try {
    let savedId = id;
    if (req.method === 'POST') {
      const { rows } = await client.query(
        `INSERT INTO care_hospitalizations
           (file_id, created_by_user_id, facility_id, free_name, stay_kind, alternative_type, started_on, ended_on, notes)
         VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9)
         RETURNING id::text`,
        [actor.fileId, actor.actorUserId, facilityId, facilityId ? '' : freeName || '', stayKind, alternativeType, startedOn, endedOn ?? null, notes || '']
      );
      savedId = String(rows[0].id);
      await writeAudit(client, actor, 'create', 'hospitalizations', savedId);
    } else {
      if (!id) return jsonError(res, 400, 'id is required');
      const existing = await client.query(
        `SELECT created_by_user_id::text, created_by_link_id::text FROM care_hospitalizations WHERE id = $1 AND file_id = $2`,
        [id, actor.fileId]
      );
      if (!existing.rows[0]) return jsonError(res, 404, 'Not found');
      if (!canMutateRow(actor, existing.rows[0].created_by_user_id, existing.rows[0].created_by_link_id)) return jsonError(res, 403, 'Forbidden');
      await client.query(
        `UPDATE care_hospitalizations SET
           facility_id = $3, free_name = $4, stay_kind = $5, alternative_type = $6,
           started_on = $7, ended_on = $8, notes = $9, updated_at = now()
         WHERE id = $1 AND file_id = $2`,
        [id, actor.fileId, facilityId, facilityId ? '' : freeName || '', stayKind, alternativeType, startedOn, endedOn ?? null, notes || '']
      );
      await writeAudit(client, actor, 'update', 'hospitalizations', id);
    }
    await replaceJunction(client, 'care_hospitalization_contacts', 'hospitalization_id', savedId!, contactIds);
    await syncSuggestion(client, actor, actor.recipientEmail || jwtUser.email, {
      context: 'hospitalization',
      freeName: facilityId ? '' : freeName || '',
      facilityId,
      targetTable: 'care_hospitalizations',
      targetId: savedId!,
    });
    const items = await listHospitalizations(client, actor.fileId, viewerId(actor), true);
    const item = items.find((it) => it.id === savedId);
    return res.status(req.method === 'POST' ? 201 : 200).json({ item });
  } catch (err) {
    if (fileMismatch(err)) return jsonError(res, 400, 'Invalid item');
    throw err;
  }
}

const HOUSING_SELECT = `
  h.id::text, h.facility_id::text, h.free_name, h.housing_type,
  h.started_on, h.ended_on, h.notes, h.created_by_user_id::text, h.created_by_link_id::text, h.created_at, h.updated_at,
  f.name_he AS facility_name
`;

function mapHousing(
  row: Record<string, unknown>,
  jwtUserId: string,
  isOwner: boolean,
  contacts: { id: string; name: string }[],
  documents: DocRow[]
) {
  return {
    ...rowMine(row, jwtUserId, isOwner),
    facilityId: row.facility_id ? String(row.facility_id) : null,
    freeName: row.free_name || '',
    placeName: placeName(row),
    housingType: row.housing_type,
    startedOn: isoDate(row.started_on),
    endedOn: isoDate(row.ended_on),
    notes: row.notes || '',
    contacts,
    documents,
  };
}

async function listHousing(client: Client, fileId: string, jwtUserId: string, isOwner: boolean) {
  const { rows } = await client.query(
    `SELECT ${HOUSING_SELECT}
       FROM care_housing_stays h
       LEFT JOIN care_facilities f ON f.id = h.facility_id
      WHERE h.file_id = $1
      ORDER BY h.started_on DESC, h.created_at DESC`,
    [fileId]
  );
  const ids = rows.map((r) => String(r.id));
  const contacts = await contactsByParent(client, 'care_housing_contacts', 'housing_stay_id', ids);
  const documents = await docsByParent(client, 'housing_stay_id', ids, jwtUserId, isOwner);
  return rows.map((r) => mapHousing(r, jwtUserId, isOwner, contacts.get(String(r.id)) || [], documents.get(String(r.id)) || []));
}

export async function handleHousing(req: VercelRequest, res: VercelResponse, client: Client, jwtUser: JwtUser) {
  const body = req.method === 'GET' ? {} : parseJsonBody(req);
  if (req.method !== 'GET' && !body) return jsonError(res, 400, 'Invalid JSON');
  const actor = await actorFor(req, res, client, jwtUser, body, 'housing', req.method === 'POST');
  if (!actor) return null;

  if (req.method === 'GET') {
    await writeAudit(client, actor, 'view', 'housing', null);
    return res.status(200).json({ items: await listHousing(client, actor.fileId, viewerId(actor), actor.actorKind === 'owner') });
  }

  const id = itemIdFrom(req, body);
  if (req.method === 'DELETE') {
    if (!id) return jsonError(res, 400, 'id is required');
    const existing = await client.query(
      `SELECT created_by_user_id::text, created_by_link_id::text FROM care_housing_stays WHERE id = $1 AND file_id = $2`,
      [id, actor.fileId]
    );
    if (!existing.rows[0]) return jsonError(res, 404, 'Not found');
    if (!canMutateRow(actor, existing.rows[0].created_by_user_id, existing.rows[0].created_by_link_id)) return jsonError(res, 403, 'Forbidden');
    await client.query(`DELETE FROM care_facility_suggestions WHERE target_id = $1`, [id]);
    await client.query(`UPDATE care_basket_services SET housing_stay_id = NULL WHERE housing_stay_id = $1`, [id]);
    await client.query(`DELETE FROM care_housing_stays WHERE id = $1`, [id]);
    await writeAudit(client, actor, 'delete', 'housing', id);
    return res.status(200).json({ ok: true });
  }

  if (req.method !== 'POST' && req.method !== 'PATCH') return jsonError(res, 405, 'Method not allowed');
  const housingType = isOneOf(body!.housingType, HOUSING_TYPES) ? body!.housingType : null;
  const facilityId = body!.facilityId === null || body!.facilityId === '' ? null : isUuid(body!.facilityId) ? body!.facilityId : undefined;
  const freeName = text(body!, 'freeName', 200);
  const startedOn = dateField(body!, 'startedOn');
  const endedOn = dateField(body!, 'endedOn');
  const notes = text(body!, 'notes', 2000);
  const contactIds = uuidList(body!.contactIds);
  if (!housingType || facilityId === undefined || startedOn === undefined || startedOn === null || contactIds === null) {
    return jsonError(res, 400, 'Invalid item');
  }
  if (!facilityId && !(freeName && freeName.trim())) return jsonError(res, 400, 'Invalid item');
  if (!(await facilityAllowed(client, facilityId, ['housing']))) return jsonError(res, 400, 'Invalid item');

  try {
    let savedId = id;
    if (req.method === 'POST') {
      const { rows } = await client.query(
        `INSERT INTO care_housing_stays
           (file_id, created_by_user_id, facility_id, free_name, housing_type, started_on, ended_on, notes)
         VALUES ($1,$2,$3,$4,$5,$6,$7,$8) RETURNING id::text`,
        [actor.fileId, actor.actorUserId, facilityId, facilityId ? '' : freeName || '', housingType, startedOn, endedOn ?? null, notes || '']
      );
      savedId = String(rows[0].id);
      await writeAudit(client, actor, 'create', 'housing', savedId);
    } else {
      if (!id) return jsonError(res, 400, 'id is required');
      const existing = await client.query(
        `SELECT created_by_user_id::text, created_by_link_id::text FROM care_housing_stays WHERE id = $1 AND file_id = $2`,
        [id, actor.fileId]
      );
      if (!existing.rows[0]) return jsonError(res, 404, 'Not found');
      if (!canMutateRow(actor, existing.rows[0].created_by_user_id, existing.rows[0].created_by_link_id)) return jsonError(res, 403, 'Forbidden');
      await client.query(
        `UPDATE care_housing_stays SET
           facility_id = $3, free_name = $4, housing_type = $5, started_on = $6, ended_on = $7, notes = $8, updated_at = now()
         WHERE id = $1 AND file_id = $2`,
        [id, actor.fileId, facilityId, facilityId ? '' : freeName || '', housingType, startedOn, endedOn ?? null, notes || '']
      );
      await writeAudit(client, actor, 'update', 'housing', id);
    }
    await replaceJunction(client, 'care_housing_contacts', 'housing_stay_id', savedId!, contactIds);
    await syncSuggestion(client, actor, actor.recipientEmail || jwtUser.email, {
      context: 'housing',
      freeName: facilityId ? '' : freeName || '',
      facilityId,
      targetTable: 'care_housing_stays',
      targetId: savedId!,
    });
    const items = await listHousing(client, actor.fileId, viewerId(actor), true);
    return res.status(req.method === 'POST' ? 201 : 200).json({ item: items.find((it) => it.id === savedId) });
  } catch (err) {
    if (fileMismatch(err)) return jsonError(res, 400, 'Invalid item');
    throw err;
  }
}

function mapDisability(row: Record<string, unknown>, jwtUserId: string, isOwner: boolean, documents: DocRow[]) {
  return {
    ...rowMine(row, jwtUserId, isOwner),
    body: row.body,
    mentalPercent: row.mental_percent || '',
    generalPercent: row.general_percent || '',
    incapacityPercent: row.incapacity_percent || '',
    temporary: Boolean(row.temporary),
    decisionOn: isoDate(row.decision_on),
    validUntil: isoDate(row.valid_until),
    notes: row.notes || '',
    documents,
  };
}

async function listDisabilities(client: Client, fileId: string, jwtUserId: string, isOwner: boolean) {
  const { rows } = await client.query(
    `SELECT id::text, body, mental_percent, general_percent, incapacity_percent, temporary,
            decision_on, valid_until, notes, created_by_user_id::text, created_by_link_id::text, created_at, updated_at
       FROM care_disabilities WHERE file_id = $1 ORDER BY created_at DESC`,
    [fileId]
  );
  const ids = rows.map((r) => String(r.id));
  const documents = await docsByParent(client, 'disability_id', ids, jwtUserId, isOwner);
  return rows.map((r) => mapDisability(r, jwtUserId, isOwner, documents.get(String(r.id)) || []));
}

export async function handleDisabilities(req: VercelRequest, res: VercelResponse, client: Client, jwtUser: JwtUser) {
  const body = req.method === 'GET' ? {} : parseJsonBody(req);
  if (req.method !== 'GET' && !body) return jsonError(res, 400, 'Invalid JSON');
  const actor = await actorFor(req, res, client, jwtUser, body, 'rights', req.method === 'POST');
  if (!actor) return null;
  if (req.method === 'GET') {
    return res.status(200).json({ items: await listDisabilities(client, actor.fileId, viewerId(actor), actor.actorKind === 'owner') });
  }
  const id = itemIdFrom(req, body);
  if (req.method === 'DELETE') {
    if (!id) return jsonError(res, 400, 'id is required');
    const existing = await client.query(
      `SELECT created_by_user_id::text, created_by_link_id::text FROM care_disabilities WHERE id = $1 AND file_id = $2`,
      [id, actor.fileId]
    );
    if (!existing.rows[0]) return jsonError(res, 404, 'Not found');
    if (!canMutateRow(actor, existing.rows[0].created_by_user_id, existing.rows[0].created_by_link_id)) return jsonError(res, 403, 'Forbidden');
    await client.query(`DELETE FROM care_disabilities WHERE id = $1`, [id]);
    await writeAudit(client, actor, 'delete', 'rights', id);
    return res.status(200).json({ ok: true });
  }
  if (req.method !== 'POST' && req.method !== 'PATCH') return jsonError(res, 405, 'Method not allowed');
  const bodyKind = isOneOf(body!.body, DISABILITY_BODIES) ? body!.body : null;
  if (!bodyKind) return jsonError(res, 400, 'Invalid item');
  const mental = text(body!, 'mentalPercent', 20) || '';
  const general = text(body!, 'generalPercent', 20) || '';
  const incapacity = text(body!, 'incapacityPercent', 20) || '';
  const temporary = typeof body!.temporary === 'boolean' ? body!.temporary : false;
  const decisionOn = dateField(body!, 'decisionOn');
  const validUntil = dateField(body!, 'validUntil');
  const notes = text(body!, 'notes', 2000) || '';
  if (req.method === 'POST') {
    const { rows } = await client.query(
      `INSERT INTO care_disabilities
         (file_id, created_by_user_id, body, mental_percent, general_percent, incapacity_percent, temporary, decision_on, valid_until, notes)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10) RETURNING id::text`,
      [actor.fileId, actor.actorUserId, bodyKind, mental, general, incapacity, temporary, decisionOn ?? null, validUntil ?? null, notes]
    );
    await writeAudit(client, actor, 'create', 'rights', String(rows[0].id));
    const items = await listDisabilities(client, actor.fileId, viewerId(actor), true);
    return res.status(201).json({ item: items.find((it) => it.id === String(rows[0].id)) });
  }
  if (!id) return jsonError(res, 400, 'id is required');
  const existing = await client.query(
    `SELECT created_by_user_id::text, created_by_link_id::text FROM care_disabilities WHERE id = $1 AND file_id = $2`,
    [id, actor.fileId]
  );
  if (!existing.rows[0]) return jsonError(res, 404, 'Not found');
  if (!canMutateRow(actor, existing.rows[0].created_by_user_id, existing.rows[0].created_by_link_id)) return jsonError(res, 403, 'Forbidden');
  await client.query(
    `UPDATE care_disabilities SET
       body = $3, mental_percent = $4, general_percent = $5, incapacity_percent = $6,
       temporary = $7, decision_on = $8, valid_until = $9, notes = $10, updated_at = now()
     WHERE id = $1 AND file_id = $2`,
    [id, actor.fileId, bodyKind, mental, general, incapacity, temporary, decisionOn ?? null, validUntil ?? null, notes]
  );
  await writeAudit(client, actor, 'update', 'rights', id);
  const items = await listDisabilities(client, actor.fileId, viewerId(actor), true);
  return res.status(200).json({ item: items.find((it) => it.id === id) });
}

async function listBaskets(client: Client, fileId: string, jwtUserId: string, isOwner: boolean) {
  const baskets = await client.query(
    `SELECT id::text, status, decision_on, valid_until, notes, created_by_user_id::text, created_by_link_id::text, created_at, updated_at
       FROM care_baskets WHERE file_id = $1 ORDER BY created_at DESC`,
    [fileId]
  );
  const services = await client.query(
    `SELECT s.id::text, s.basket_id::text, s.service_type, s.status, s.facility_id::text, s.free_name,
            s.housing_stay_id::text, s.started_on, s.ended_on, s.notes, s.created_by_user_id::text, s.created_by_link_id::text, s.created_at, s.updated_at,
            f.name_he AS facility_name
       FROM care_basket_services s
       LEFT JOIN care_facilities f ON f.id = s.facility_id
      WHERE s.file_id = $1
      ORDER BY s.created_at DESC`,
    [fileId]
  );
  const ids = baskets.rows.map((r) => String(r.id));
  const documents = await docsByParent(client, 'basket_id', ids, jwtUserId, isOwner);
  return baskets.rows.map((row) => ({
    ...rowMine(row, jwtUserId, isOwner),
    status: row.status,
    decisionOn: isoDate(row.decision_on),
    validUntil: isoDate(row.valid_until),
    notes: row.notes || '',
    documents: documents.get(String(row.id)) || [],
    services: services.rows
      .filter((s) => String(s.basket_id) === String(row.id))
      .map((s) => ({
        ...rowMine(s, jwtUserId, isOwner),
        basketId: String(s.basket_id),
        serviceType: s.service_type,
        status: s.status,
        facilityId: s.facility_id ? String(s.facility_id) : null,
        freeName: s.free_name || '',
        placeName: placeName(s),
        housingStayId: s.housing_stay_id ? String(s.housing_stay_id) : null,
        startedOn: isoDate(s.started_on),
        endedOn: isoDate(s.ended_on),
        notes: s.notes || '',
      })),
  }));
}

const MIGRATED_RIGHTS = [
  'disability_mental',
  'disability_general',
  'work_incapacity',
  'rehab_basket',
  'special_services',
  'hostile_actions',
];

function mapClaim(row: Record<string, unknown>, jwtUserId: string, isOwner: boolean, documents: DocRow[]) {
  return {
    ...rowMine(row, jwtUserId, isOwner),
    kind: row.kind,
    status: row.status,
    figure: row.figure || '',
    delivery: row.delivery || '',
    temporary: Boolean(row.temporary),
    decisionOn: isoDate(row.decision_on),
    validUntil: isoDate(row.valid_until),
    notes: row.notes || '',
    documents,
  };
}

async function listBenefitClaims(client: Client, fileId: string, jwtUserId: string, isOwner: boolean) {
  const { rows } = await client.query(
    `SELECT id::text, kind, status, figure, delivery, temporary, decision_on, valid_until, notes,
            created_by_user_id::text, created_by_link_id::text, created_at, updated_at
       FROM care_benefit_claims WHERE file_id = $1 ORDER BY created_at DESC`,
    [fileId]
  );
  const ids = rows.map((r) => String(r.id));
  const documents = await docsByParent(client, 'claim_id', ids, jwtUserId, isOwner);
  return rows.map((r) => mapClaim(r, jwtUserId, isOwner, documents.get(String(r.id)) || []));
}

export async function handleBenefitClaims(req: VercelRequest, res: VercelResponse, client: Client, jwtUser: JwtUser) {
  const body = req.method === 'GET' ? {} : parseJsonBody(req);
  if (req.method !== 'GET' && !body) return jsonError(res, 400, 'Invalid JSON');
  const actor = await actorFor(req, res, client, jwtUser, body, 'rights', req.method === 'POST');
  if (!actor) return null;
  if (req.method === 'GET') {
    return res.status(200).json({
      items: await listBenefitClaims(client, actor.fileId, viewerId(actor), actor.actorKind === 'owner'),
    });
  }
  const id = itemIdFrom(req, body);
  if (req.method === 'DELETE') {
    if (!id) return jsonError(res, 400, 'id is required');
    const existing = await client.query(
      `SELECT created_by_user_id::text, created_by_link_id::text FROM care_benefit_claims WHERE id = $1 AND file_id = $2`,
      [id, actor.fileId]
    );
    if (!existing.rows[0]) return jsonError(res, 404, 'Not found');
    if (!canMutateRow(actor, existing.rows[0].created_by_user_id, existing.rows[0].created_by_link_id)) return jsonError(res, 403, 'Forbidden');
    await client.query(`DELETE FROM care_benefit_claims WHERE id = $1`, [id]);
    await writeAudit(client, actor, 'delete', 'rights', id);
    return res.status(200).json({ ok: true });
  }
  if (req.method !== 'POST' && req.method !== 'PATCH') return jsonError(res, 405, 'Method not allowed');
  const kind = isOneOf(body!.kind, CLAIM_KINDS) ? body!.kind : null;
  const status = isOneOf(body!.status, RIGHTS_STATUSES) ? body!.status : null;
  if (!kind || !status) return jsonError(res, 400, 'Invalid item');
  const figure = text(body!, 'figure', 20) || '';
  const temporary = typeof body!.temporary === 'boolean' ? body!.temporary : false;
  const decisionOn = dateField(body!, 'decisionOn');
  const validUntil = dateField(body!, 'validUntil');
  const notes = text(body!, 'notes', 2000) || '';
  if (req.method === 'POST') {
    const { rows } = await client.query(
      `INSERT INTO care_benefit_claims
         (file_id, created_by_user_id, kind, status, figure, delivery, temporary, decision_on, valid_until, notes)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10) RETURNING id::text`,
      [actor.fileId, actor.actorUserId, kind, status, figure, '', temporary, decisionOn ?? null, validUntil ?? null, notes]
    );
    await writeAudit(client, actor, 'create', 'rights', String(rows[0].id));
    const items = await listBenefitClaims(client, actor.fileId, viewerId(actor), true);
    return res.status(201).json({ item: items.find((it) => it.id === String(rows[0].id)) });
  }
  if (!id) return jsonError(res, 400, 'id is required');
  const existing = await client.query(
    `SELECT created_by_user_id::text, created_by_link_id::text, kind FROM care_benefit_claims WHERE id = $1 AND file_id = $2`,
    [id, actor.fileId]
  );
  if (!existing.rows[0]) return jsonError(res, 404, 'Not found');
  if (!canMutateRow(actor, existing.rows[0].created_by_user_id, existing.rows[0].created_by_link_id)) return jsonError(res, 403, 'Forbidden');
  if (existing.rows[0].kind !== kind) return jsonError(res, 400, 'Invalid item');
  await client.query(
    `UPDATE care_benefit_claims SET
       status = $3, figure = $4, delivery = $5, temporary = $6, decision_on = $7, valid_until = $8, notes = $9, updated_at = now()
     WHERE id = $1 AND file_id = $2`,
    [id, actor.fileId, status, figure, '', temporary, decisionOn ?? null, validUntil ?? null, notes]
  );
  await writeAudit(client, actor, 'update', 'rights', id);
  const items = await listBenefitClaims(client, actor.fileId, viewerId(actor), true);
  return res.status(200).json({ item: items.find((it) => it.id === id) });
}

export async function handleBaskets(req: VercelRequest, res: VercelResponse, client: Client, jwtUser: JwtUser) {
  const body = req.method === 'GET' ? {} : parseJsonBody(req);
  if (req.method !== 'GET' && !body) return jsonError(res, 400, 'Invalid JSON');
  const actor = await actorFor(req, res, client, jwtUser, body, 'rights', req.method === 'POST');
  if (!actor) return null;
  if (req.method === 'GET') {
    await writeAudit(client, actor, 'view', 'rights', null);
    const legacy = await client.query(
      `SELECT id::text, kind, status, percent_a, percent_b, valid_until, summary, notes, created_by_user_id::text, created_by_link_id::text, created_at
         FROM care_rights
        WHERE file_id = $1
          AND NOT (kind = ANY($2::text[]))
        ORDER BY created_at DESC`,
      [actor.fileId, MIGRATED_RIGHTS]
    );
    return res.status(200).json({
      disabilities: await listDisabilities(client, actor.fileId, viewerId(actor), actor.actorKind === 'owner'),
      baskets: await listBaskets(client, actor.fileId, viewerId(actor), actor.actorKind === 'owner'),
      claims: await listBenefitClaims(client, actor.fileId, viewerId(actor), actor.actorKind === 'owner'),
      legacy: legacy.rows.map((r) => ({
        id: String(r.id),
        kind: r.kind,
        status: r.status,
        percentA: r.percent_a || '',
        percentB: r.percent_b || '',
        validUntil: isoDate(r.valid_until),
        summary: r.summary || '',
        notes: r.notes || '',
        mine: actor.actorKind === 'owner' || r.created_by_user_id === viewerId(actor) || r.created_by_link_id === viewerId(actor),
      })),
    });
  }
  const id = itemIdFrom(req, body);
  if (req.method === 'DELETE') {
    if (!id) return jsonError(res, 400, 'id is required');
    const existing = await client.query(
      `SELECT created_by_user_id::text, created_by_link_id::text FROM care_baskets WHERE id = $1 AND file_id = $2`,
      [id, actor.fileId]
    );
    if (!existing.rows[0]) return jsonError(res, 404, 'Not found');
    if (!canMutateRow(actor, existing.rows[0].created_by_user_id, existing.rows[0].created_by_link_id)) return jsonError(res, 403, 'Forbidden');
    await client.query(`DELETE FROM care_baskets WHERE id = $1`, [id]);
    await writeAudit(client, actor, 'delete', 'rights', id);
    return res.status(200).json({ ok: true });
  }
  if (req.method !== 'POST' && req.method !== 'PATCH') return jsonError(res, 405, 'Method not allowed');
  const status = isOneOf(body!.status, RIGHTS_STATUSES) ? body!.status : null;
  if (!status) return jsonError(res, 400, 'Invalid item');
  const decisionOn = dateField(body!, 'decisionOn');
  const validUntil = dateField(body!, 'validUntil');
  const notes = text(body!, 'notes', 2000) || '';
  if (req.method === 'POST') {
    const { rows } = await client.query(
      `INSERT INTO care_baskets (file_id, created_by_user_id, status, decision_on, valid_until, notes)
       VALUES ($1,$2,$3,$4,$5,$6) RETURNING id::text`,
      [actor.fileId, actor.actorUserId, status, decisionOn ?? null, validUntil ?? null, notes]
    );
    await writeAudit(client, actor, 'create', 'rights', String(rows[0].id));
    const baskets = await listBaskets(client, actor.fileId, viewerId(actor), true);
    return res.status(201).json({ item: baskets.find((it) => it.id === String(rows[0].id)) });
  }
  if (!id) return jsonError(res, 400, 'id is required');
  const existing = await client.query(
    `SELECT created_by_user_id::text, created_by_link_id::text FROM care_baskets WHERE id = $1 AND file_id = $2`,
    [id, actor.fileId]
  );
  if (!existing.rows[0]) return jsonError(res, 404, 'Not found');
  if (!canMutateRow(actor, existing.rows[0].created_by_user_id, existing.rows[0].created_by_link_id)) return jsonError(res, 403, 'Forbidden');
  await client.query(
    `UPDATE care_baskets SET status = $3, decision_on = $4, valid_until = $5, notes = $6, updated_at = now()
      WHERE id = $1 AND file_id = $2`,
    [id, actor.fileId, status, decisionOn ?? null, validUntil ?? null, notes]
  );
  await writeAudit(client, actor, 'update', 'rights', id);
  const baskets = await listBaskets(client, actor.fileId, viewerId(actor), true);
  return res.status(200).json({ item: baskets.find((it) => it.id === id) });
}

export async function handleBasketServices(
  req: VercelRequest,
  res: VercelResponse,
  client: Client,
  jwtUser: JwtUser
) {
  const body = req.method === 'GET' ? {} : parseJsonBody(req);
  if (req.method !== 'GET' && !body) return jsonError(res, 400, 'Invalid JSON');
  const actor = await actorFor(req, res, client, jwtUser, body, 'rights', req.method === 'POST');
  if (!actor) return null;
  if (req.method === 'GET') {
    return res.status(200).json({ baskets: await listBaskets(client, actor.fileId, viewerId(actor), actor.actorKind === 'owner') });
  }
  const id = itemIdFrom(req, body);
  if (req.method === 'DELETE') {
    if (!id) return jsonError(res, 400, 'id is required');
    const existing = await client.query(
      `SELECT created_by_user_id::text, created_by_link_id::text FROM care_basket_services WHERE id = $1 AND file_id = $2`,
      [id, actor.fileId]
    );
    if (!existing.rows[0]) return jsonError(res, 404, 'Not found');
    if (!canMutateRow(actor, existing.rows[0].created_by_user_id, existing.rows[0].created_by_link_id)) return jsonError(res, 403, 'Forbidden');
    await client.query(`DELETE FROM care_facility_suggestions WHERE target_id = $1`, [id]);
    await client.query(`DELETE FROM care_basket_services WHERE id = $1`, [id]);
    await writeAudit(client, actor, 'delete', 'rights', id);
    return res.status(200).json({ ok: true });
  }
  if (req.method !== 'POST' && req.method !== 'PATCH') return jsonError(res, 405, 'Method not allowed');
  const basketId = isUuid(body!.basketId) ? body!.basketId : null;
  const serviceType = isOneOf(body!.serviceType, BASKET_SERVICE_TYPES) ? body!.serviceType : null;
  const status = isOneOf(body!.status, BASKET_SERVICE_STATUSES) ? body!.status : null;
  const facilityId = body!.facilityId === null || body!.facilityId === '' ? null : isUuid(body!.facilityId) ? body!.facilityId : undefined;
  const freeName = text(body!, 'freeName', 200) || '';
  const housingStayId =
    body!.housingStayId === null || body!.housingStayId === '' ? null : isUuid(body!.housingStayId) ? body!.housingStayId : undefined;
  const startedOn = dateField(body!, 'startedOn');
  const endedOn = dateField(body!, 'endedOn');
  const notes = text(body!, 'notes', 2000) || '';
  if (!basketId || !serviceType || !status || facilityId === undefined || housingStayId === undefined) {
    return jsonError(res, 400, 'Invalid item');
  }
  if (!(await facilityAllowed(client, facilityId, FACILITY_KINDS))) return jsonError(res, 400, 'Invalid item');
  const basket = await client.query(`SELECT 1 FROM care_baskets WHERE id = $1 AND file_id = $2`, [basketId, actor.fileId]);
  if (!basket.rows[0]) return jsonError(res, 400, 'Invalid item');
  try {
    let savedId = id;
    if (req.method === 'POST') {
      const { rows } = await client.query(
        `INSERT INTO care_basket_services
           (file_id, basket_id, created_by_user_id, service_type, status, facility_id, free_name, housing_stay_id, started_on, ended_on, notes)
         VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11) RETURNING id::text`,
        [
          actor.fileId,
          basketId,
          actor.actorUserId,
          serviceType,
          status,
          facilityId,
          facilityId ? '' : freeName,
          serviceType === 'housing' ? housingStayId : null,
          startedOn ?? null,
          endedOn ?? null,
          notes,
        ]
      );
      savedId = String(rows[0].id);
      await writeAudit(client, actor, 'create', 'rights', savedId);
    } else {
      if (!id) return jsonError(res, 400, 'id is required');
      const existing = await client.query(
        `SELECT created_by_user_id::text, created_by_link_id::text FROM care_basket_services WHERE id = $1 AND file_id = $2`,
        [id, actor.fileId]
      );
      if (!existing.rows[0]) return jsonError(res, 404, 'Not found');
      if (!canMutateRow(actor, existing.rows[0].created_by_user_id, existing.rows[0].created_by_link_id)) return jsonError(res, 403, 'Forbidden');
      await client.query(
        `UPDATE care_basket_services SET
           basket_id = $3, service_type = $4, status = $5, facility_id = $6, free_name = $7,
           housing_stay_id = $8, started_on = $9, ended_on = $10, notes = $11, updated_at = now()
         WHERE id = $1 AND file_id = $2`,
        [
          id,
          actor.fileId,
          basketId,
          serviceType,
          status,
          facilityId,
          facilityId ? '' : freeName,
          serviceType === 'housing' ? housingStayId : null,
          startedOn ?? null,
          endedOn ?? null,
          notes,
        ]
      );
      await writeAudit(client, actor, 'update', 'rights', id);
    }
    await syncSuggestion(client, actor, actor.recipientEmail || jwtUser.email, {
      context: 'basket',
      freeName: facilityId ? '' : freeName,
      facilityId,
      targetTable: 'care_basket_services',
      targetId: savedId!,
    });
    const baskets = await listBaskets(client, actor.fileId, viewerId(actor), true);
    const item = baskets.flatMap((b) => b.services).find((s) => s.id === savedId);
    return res.status(req.method === 'POST' ? 201 : 200).json({ item });
  } catch (err) {
    if (fileMismatch(err)) return jsonError(res, 400, 'Invalid item');
    throw err;
  }
}

export async function loadContactStayLinks(client: Client, fileId: string) {
  const hosp = await client.query(
    `SELECT j.contact_id::text, j.hospitalization_id::text
       FROM care_hospitalization_contacts j
       JOIN care_hospitalizations h ON h.id = j.hospitalization_id
      WHERE h.file_id = $1`,
    [fileId]
  );
  const housing = await client.query(
    `SELECT j.contact_id::text, j.housing_stay_id::text
       FROM care_housing_contacts j
       JOIN care_housing_stays h ON h.id = j.housing_stay_id
      WHERE h.file_id = $1`,
    [fileId]
  );
  const hospitalizations = new Map<string, string[]>();
  const stays = new Map<string, string[]>();
  for (const row of hosp.rows) {
    const list = hospitalizations.get(String(row.contact_id)) || [];
    list.push(String(row.hospitalization_id));
    hospitalizations.set(String(row.contact_id), list);
  }
  for (const row of housing.rows) {
    const list = stays.get(String(row.contact_id)) || [];
    list.push(String(row.housing_stay_id));
    stays.set(String(row.contact_id), list);
  }
  return { hospitalizations, housing: stays };
}

export async function replaceContactStayLinks(
  client: Client,
  fileId: string,
  contactId: string,
  hospitalizationIds: string[] | null,
  housingStayIds: string[] | null
) {
  if (hospitalizationIds) {
    const { rows } = await client.query(
      `SELECT id::text FROM care_hospitalizations WHERE file_id = $1 AND id = ANY($2::uuid[])`,
      [fileId, hospitalizationIds.length ? hospitalizationIds : ['00000000-0000-0000-0000-000000000000']]
    );
    if (rows.length !== hospitalizationIds.length) return false;
    await client.query(`DELETE FROM care_hospitalization_contacts WHERE contact_id = $1`, [contactId]);
    if (hospitalizationIds.length) {
      await client.query(
        `INSERT INTO care_hospitalization_contacts (hospitalization_id, contact_id)
         SELECT x, $1 FROM unnest($2::uuid[]) AS x`,
        [contactId, hospitalizationIds]
      );
    }
  }
  if (housingStayIds) {
    const { rows } = await client.query(
      `SELECT id::text FROM care_housing_stays WHERE file_id = $1 AND id = ANY($2::uuid[])`,
      [fileId, housingStayIds.length ? housingStayIds : ['00000000-0000-0000-0000-000000000000']]
    );
    if (rows.length !== housingStayIds.length) return false;
    await client.query(`DELETE FROM care_housing_contacts WHERE contact_id = $1`, [contactId]);
    if (housingStayIds.length) {
      await client.query(
        `INSERT INTO care_housing_contacts (housing_stay_id, contact_id)
         SELECT x, $1 FROM unnest($2::uuid[]) AS x`,
        [contactId, housingStayIds]
      );
    }
  }
  return true;
}

export async function fillStayShare(client: Client, actor: CareActor, out: Record<string, unknown>) {
  if (canReadSection(actor, 'hospitalizations')) {
    out.hospitalizations = await listHospitalizations(client, actor.fileId, '', false);
  }
  if (canReadSection(actor, 'housing')) {
    out.housingStays = await listHousing(client, actor.fileId, '', false);
  }
  if (canReadSection(actor, 'rights')) {
    out.disabilities = await listDisabilities(client, actor.fileId, '', false);
    out.baskets = await listBaskets(client, actor.fileId, '', false);
    out.claims = await listBenefitClaims(client, actor.fileId, '', false);
  }
}
