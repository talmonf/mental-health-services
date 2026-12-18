/**
 * POST /api/directory-entry-touch
 * Body: { "entry_id": "<same as data-entry-id on cards>" }
 * Sets directory_entries.last_accessed = now() for that row (no-op if entry_id unknown).
 *
 * GET /api/directory-cards (rewritten here) returns visible card edits and eligibility.
 * Eligibility is not painted on the card; the page publishes set values as JSON-LD.
 * Each card also lists its approved glossary term keys (glossary_card_links, migration 064),
 * its indicators, and for an organization's general card the ids of its member cards (077).
 * A card with hidden = true (migration 101) is marked so the page can leave it out.
 *
 * Env: DATABASE_URL (same as /api/analytics)
 *
 * Migration: scripts/directory_entries_add_update_details_last_accessed.sql
 *            scripts/045_directory_card_edits.sql
 */
import type { VercelRequest, VercelResponse } from '@vercel/node';
import { Client } from 'pg';
import { pgClient } from '../lib/db';

const ALLOWED_ORIGINS = process.env.ANALYTICS_ALLOWED_ORIGINS
  ? process.env.ANALYTICS_ALLOWED_ORIGINS.split(',').map((o) => o.trim())
  : ['*'];

function normalizePgSslMode(connectionString: string): string {
  try {
    const u = new URL(connectionString);
    const mode = u.searchParams.get('sslmode');
    if (mode === 'prefer' || mode === 'require' || mode === 'verify-ca') {
      u.searchParams.set('sslmode', 'verify-full');
    }
    return u.toString();
  } catch {
    return connectionString;
  }
}

function corsHeaders(origin: string | undefined): Record<string, string> {
  const allowOrigin =
    ALLOWED_ORIGINS[0] === '*' || (origin && ALLOWED_ORIGINS.includes(origin))
      ? origin || '*'
      : ALLOWED_ORIGINS[0];
  return {
    'Access-Control-Allow-Origin': allowOrigin,
    'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type',
    'Access-Control-Max-Age': '86400',
  };
}

/** Same shape as data-entry-id on cards (mhGetEntryId); reject control chars only. */
function sanitizeEntryId(raw: unknown): string | null {
  if (typeof raw !== 'string') return null;
  const t = raw.trim();
  if (!t || t.length > 255) return null;
  if (/[\x00-\x08\x0b\x0c\x0e-\x1f]/.test(t)) return null;
  return t;
}

function isoTime(value: unknown): string | null {
  if (value == null || value === '') return null;
  if (value instanceof Date) return value.toISOString();
  return String(value);
}

/** Empty indicator objects used to be left out of the payload. Keep that. */
function indicatorsOrNull(value: unknown): unknown {
  if (!value || typeof value !== 'object' || Array.isArray(value)) return null;
  if (Object.keys(value as Record<string, unknown>).length === 0) return null;
  return value;
}

async function handlePublicCards(res: VercelResponse) {
  if (!process.env.DATABASE_URL) {
    return res.status(500).json({ error: 'Server misconfiguration' });
  }
  const client = pgClient();
  try {
    await client.connect();
    let rows: Array<Record<string, unknown>>;
    let includeHidden = false;
    let includeSiteLanguages = false;
    let includeIndicators = false;
    // One read of the card table. Asking information_schema first, then reading
    // indicators in a second pass, was an extra round trip on every page view.
    try {
      const result = await client.query(
        `SELECT id, card_key, row_id, public_fields, eligibility, sites, public_edited_at, hidden, translations, site_languages, indicators
           FROM directory_card_edits
          ORDER BY row_id, id`
      );
      rows = result.rows;
      includeHidden = true;
      includeSiteLanguages = true;
      includeIndicators = true;
    } catch (err) {
      const code = err && typeof err === 'object' && 'code' in err ? String((err as { code?: string }).code) : '';
      if (code !== '42703') throw err;
      const result = await client.query(
        `SELECT id, card_key, row_id, public_fields, eligibility, public_edited_at
           FROM directory_card_edits
          ORDER BY row_id, id`
      );
      rows = result.rows;
    }
    const termsByCard = new Map<string, string[]>();
    try {
      const links = await client.query(
        `SELECT term_key, card_key FROM glossary_card_links WHERE status = 'approved' ORDER BY term_key`
      );
      links.rows.forEach((link) => {
        const key = String(link.card_key).replace(/\r/g, '');
        if (!termsByCard.has(key)) termsByCard.set(key, []);
        termsByCard.get(key)!.push(String(link.term_key));
      });
    } catch (err) {
      const code = err && typeof err === 'object' && 'code' in err ? String((err as { code?: string }).code) : '';
      if (code !== '42P01') throw err;
    }
    // Migration 077. Before it runs, cards carry no organization members.
    const membersByCard = new Map<string, number[]>();
    try {
      const links = await client.query(
        `SELECT l.org_card_key, c.id
           FROM card_org_links l
           JOIN directory_card_edits c ON c.card_key = l.member_card_key
          ORDER BY l.org_card_key, l.sort_order, c.row_id, c.id`
      );
      links.rows.forEach((link) => {
        const key = String(link.org_card_key).replace(/\r/g, '');
        if (!membersByCard.has(key)) membersByCard.set(key, []);
        membersByCard.get(key)!.push(Number(link.id));
      });
    } catch (err) {
      const code = err && typeof err === 'object' && 'code' in err ? String((err as { code?: string }).code) : '';
      if (code !== '42P01' && code !== '42703') throw err;
    }
    res.setHeader('Cache-Control', 'no-cache');
    const hiddenIds = new Set(
      includeHidden ? rows.filter((row) => row.hidden === true).map((row) => Number(row.id)) : []
    );
    return res.status(200).json({
      siteLanguagesInstalled: includeSiteLanguages,
      cards: rows.map((row) => ({
        id: Number(row.id),
        // index.html is served with \n line breaks; keys seeded on Windows carry \r\n.
        cardKey: String(row.card_key || '').replace(/\r/g, ''),
        rowId: Number(row.row_id),
        publicFields: row.public_fields && typeof row.public_fields === 'object' ? row.public_fields : {},
        translations: row.translations && typeof row.translations === 'object' && !Array.isArray(row.translations) ? row.translations : {},
        ...(includeSiteLanguages ? { siteLanguages: row.site_languages && typeof row.site_languages === 'object' && !Array.isArray(row.site_languages) ? row.site_languages : {} } : {}),
        eligibility: row.eligibility && typeof row.eligibility === 'object' ? row.eligibility : {},
        sites: Array.isArray(row.sites) ? row.sites : [],
        terms: termsByCard.get(String(row.card_key || '').replace(/\r/g, '')) || [],
        indicators: includeIndicators ? indicatorsOrNull(row.indicators) : null,
        orgMembers: (membersByCard.get(String(row.card_key || '').replace(/\r/g, '')) || []).filter((id) => !hiddenIds.has(id)),
        publicEditedAt: isoTime(row.public_edited_at),
        ...(includeHidden ? { hidden: row.hidden === true } : {}),
      })),
    });
  } catch (err) {
    const code = err && typeof err === 'object' && 'code' in err ? String((err as { code?: string }).code) : '';
    if (code === '42P01') {
      res.setHeader('Cache-Control', 'no-cache');
      return res.status(200).json({ cards: [] });
    }
    console.error('directory-cards error:', err);
    return res.status(500).json({ error: 'Failed to load' });
  } finally {
    await client.end().catch(() => {});
  }
}

export default async function handler(req: VercelRequest, res: VercelResponse) {
  const origin = req.headers.origin as string | undefined;
  const headers = corsHeaders(origin);
  Object.entries(headers).forEach(([k, v]) => res.setHeader(k, v));

  if (req.method === 'OPTIONS') {
    return res.status(204).end();
  }

  if (req.method === 'GET') {
    return handlePublicCards(res);
  }

  if (req.method !== 'POST') {
    return res.status(405).json({ error: 'Method not allowed' });
  }

  let body: unknown;
  try {
    body = typeof req.body === 'string' ? JSON.parse(req.body) : req.body;
  } catch {
    return res.status(400).json({ error: 'Invalid JSON' });
  }

  const entryId = sanitizeEntryId((body as { entry_id?: unknown })?.entry_id);
  if (!entryId) {
    return res.status(400).json({ error: 'Invalid entry_id' });
  }

  const databaseUrl = process.env.DATABASE_URL;
  if (!databaseUrl) {
    return res.status(500).json({ error: 'Server misconfiguration' });
  }

  const client = new Client({ connectionString: normalizePgSslMode(databaseUrl) });
  try {
    await client.connect();
    await client.query(
      `UPDATE directory_entries
       SET last_accessed = now()
       WHERE entry_id = $1`,
      [entryId]
    );
  } catch (err) {
    console.error('directory-entry-touch error:', err);
    return res.status(500).json({ error: 'Failed to update' });
  } finally {
    await client.end().catch(() => {});
  }

  return res.status(204).end();
}
