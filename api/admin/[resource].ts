/**
 * One Serverless Function for /api/admin/analytics, /api/admin/users,
 * /api/admin/updates, /api/admin/questions, /api/admin/faq, /api/admin/directory,
 * and the internal resources in lib/admin-internal.ts (audit, verification, contacts,
 * card-contacts, google-connect, google-callback, glossary-links) and
 * lib/admin-searches.ts (searches).
 * See api/auth/[action].ts for why these are not separate files.
 */
import type { VercelRequest, VercelResponse } from '@vercel/node';
import { handleAdminFacilities } from '../../lib/admin-facilities';
import {
  handleAudit,
  handleCardContacts,
  handleContacts,
  handleGlossaryLinks,
  handleGoogleCallback,
  handleGoogleConnect,
  handleVerification,
} from '../../lib/admin-internal';
import { handleSearches } from '../../lib/admin-searches';
import { getAuthFromRequest, originAllowed, parseJsonBody, sessionAndPasswordStillValid, setAuthCors } from '../../lib/auth';
import { pgClient } from '../../lib/db';
import {
  DirectoryCardError,
  eligibilityEqual,
  hasEligibility,
  indicatorsEqual,
  normalizeEligibility,
  normalizeIndicators,
  normalizePublicFields,
  normalizeSites,
  normalizeSiteLanguages,
  normalizeTranslations,
  publicFieldsEqual,
  siteLanguagesEqual,
  sitesEqual,
  translationsEqual,
} from '../../lib/directory-cards';
import { enqueueImmediateEmails, processOutbox } from '../../lib/email';
import {
  classifyDestination,
  classifySource,
  GUIDE_PAGES,
  GUIDE_PAGES_EN,
  normalizePath,
  pageLabel,
  sourceDetail,
  tallyCounts,
} from '../../lib/guide-pages';
import {
  ADMIN_USER_COLUMNS,
  adminUserFromRow,
  USER_PUBLIC_COLUMNS,
  userIsAdmin,
} from '../../lib/users';
import type { Client } from 'pg';

const DEEP_LINK_TYPES = [
  'search_link_copied',
  'card_link_copied',
  'section_link_copied',
  'search_link_opened',
  'card_link_opened',
  'section_link_opened',
] as const;

const EVENT_TYPES = ['page_view', 'search', 'click', 'deep-link'] as const;
const DEVICES = ['mobile', 'desktop', 'tablet'] as const;
const AUDIENCES = ['signed-in', 'anonymous'] as const;

function resourceName(req: VercelRequest): string {
  const raw = req.query.resource;
  return typeof raw === 'string' ? raw : Array.isArray(raw) ? raw[0] || '' : '';
}

function qstr(query: VercelRequest['query'], key: string): string {
  const raw = query[key];
  const v = typeof raw === 'string' ? raw : Array.isArray(raw) ? raw[0] || '' : '';
  return v.trim();
}

function qstrList(query: VercelRequest['query'], key: string): string[] {
  const raw = query[key];
  const list = raw == null ? [] : Array.isArray(raw) ? raw : [raw];
  return list.map((v) => String(v).trim()).filter(Boolean);
}

function isYmd(v: string): boolean {
  return /^\d{4}-\d{2}-\d{2}$/.test(v);
}

function isUuid(v: string): boolean {
  return /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(v);
}

const CONTACT_TYPES_SQL = `'phone', 'whatsapp', 'website', 'email', 'map', 'download'`;
const GLOSSARY_CROSSING_TYPES_SQL = `'glossary_to_card', 'glossary_to_cards', 'card_to_glossary', 'cards_to_glossary'`;
const SECTION_NAV_RE = '^(subcategory_|category_|subsection_|group_)';
const EXCLUDE_USER_CAP = 20;

type SqlFilter = {
  dateWhere: string;
  dateParams: unknown[];
  eventWhere: string;
  eventParams: unknown[];
  scopeWhere: string;
  scopeParams: unknown[];
  days: number;
  from: string | null;
  to: string | null;
  eventType: string;
  device: string;
  audience: string;
  country: string;
  section: string;
  userId: string;
  excludeAdmins: boolean;
  excludeUserIds: string[];
};

function parseAnalyticsFilters(query: VercelRequest['query']): SqlFilter {
  const from = isYmd(qstr(query, 'from')) ? qstr(query, 'from') : '';
  const to = isYmd(qstr(query, 'to')) ? qstr(query, 'to') : '';
  const eventTypeRaw = qstr(query, 'event_type');
  const deviceRaw = qstr(query, 'device');
  const audienceRaw = qstr(query, 'audience');
  const country = qstr(query, 'country').slice(0, 80);
  const section = qstr(query, 'section').slice(0, 80);
  const userIdRaw = qstr(query, 'user_id');
  const userId = isUuid(userIdRaw) ? userIdRaw : '';
  const excludeAdminsRaw = qstr(query, 'exclude_admins');
  const excludeAdmins = excludeAdminsRaw === '' ? true : excludeAdminsRaw !== '0' && excludeAdminsRaw !== 'false';
  const excludeUserIds = [...new Set(qstrList(query, 'exclude_user').filter(isUuid))].slice(0, EXCLUDE_USER_CAP);
  const eventType = (EVENT_TYPES as readonly string[]).includes(eventTypeRaw) ? eventTypeRaw : '';
  const device = (DEVICES as readonly string[]).includes(deviceRaw) ? deviceRaw : '';
  const audience = (AUDIENCES as readonly string[]).includes(audienceRaw) ? audienceRaw : '';

  let dateWhere: string;
  let dateParams: unknown[];
  let days: number;
  let fromOut: string | null = null;
  let toOut: string | null = null;

  if (from && to) {
    const fromTime = Date.parse(`${from}T00:00:00Z`);
    const toTime = Date.parse(`${to}T00:00:00Z`);
    let start = from;
    let end = to;
    if (Number.isFinite(fromTime) && Number.isFinite(toTime) && toTime < fromTime) {
      start = to;
      end = from;
    }
    const startMs = Date.parse(`${start}T00:00:00Z`);
    const endMs = Date.parse(`${end}T00:00:00Z`);
    const span = Math.max(1, Math.round((endMs - startMs) / 86400000) + 1);
    if (span > 365) {
      const clipped = new Date(endMs - 364 * 86400000);
      start = clipped.toISOString().slice(0, 10);
      days = 365;
    } else {
      days = span;
    }
    dateWhere = `occurred_at >= $1::date AND occurred_at < ($2::date + interval '1 day')`;
    dateParams = [start, end];
    fromOut = start;
    toOut = end;
  } else {
    days = Math.min(Math.max(Number(qstr(query, 'days')) || 30, 1), 365);
    dateWhere = `occurred_at > now() - ($1 || ' days')::interval`;
    dateParams = [days];
  }

  const extra: string[] = [];
  const eventParams = [...dateParams];
  const scopeExtra: string[] = [];
  const scopeParams = [...dateParams];
  const add = (sql: string, value: unknown) => {
    eventParams.push(value);
    extra.push(sql.replace('?', `$${eventParams.length}`));
  };
  const addScope = (sql: string, value: unknown) => {
    scopeParams.push(value);
    scopeExtra.push(sql.replace('?', `$${scopeParams.length}`));
  };
  const addBoth = (sql: string, value: unknown) => {
    add(sql, value);
    addScope(sql, value);
  };

  if (eventType === 'deep-link') {
    extra.push(`event_type IN (${DEEP_LINK_TYPES.map((t) => `'${t}'`).join(', ')})`);
  } else if (eventType) {
    add('event_type = ?', eventType);
  }
  if (device) addBoth('device_type = ?', device);
  if (audience === 'signed-in') {
    extra.push('user_id IS NOT NULL');
    scopeExtra.push('user_id IS NOT NULL');
  }
  if (audience === 'anonymous') {
    extra.push('user_id IS NULL');
    scopeExtra.push('user_id IS NULL');
  }
  if (country) addBoth('country = ?', country);
  if (section) add('section = ?', section);

  if (userId) {
    addBoth('user_id = ?', userId);
  } else {
    if (excludeAdmins) {
      const hideAdmins = `(user_id IS NULL OR user_id NOT IN (SELECT id FROM users WHERE is_admin))`;
      extra.push(hideAdmins);
      scopeExtra.push(hideAdmins);
    }
    if (excludeUserIds.length) {
      eventParams.push(excludeUserIds);
      extra.push(`(user_id IS NULL OR user_id <> ALL($${eventParams.length}::uuid[]))`);
      scopeParams.push(excludeUserIds);
      scopeExtra.push(`(user_id IS NULL OR user_id <> ALL($${scopeParams.length}::uuid[]))`);
    }
  }

  const eventWhere = extra.length ? `${dateWhere} AND ${extra.join(' AND ')}` : dateWhere;
  const scopeWhere = scopeExtra.length ? `${dateWhere} AND ${scopeExtra.join(' AND ')}` : dateWhere;

  return {
    dateWhere,
    dateParams,
    eventWhere,
    eventParams,
    scopeWhere,
    scopeParams,
    days,
    from: fromOut,
    to: toOut,
    eventType,
    device,
    audience,
    country,
    section,
    userId,
    excludeAdmins,
    excludeUserIds,
  };
}

async function requireAdmin(req: VercelRequest, res: VercelResponse, client: Client): Promise<boolean> {
  const jwtUser = await getAuthFromRequest(req);
  if (!jwtUser) {
    res.status(401).json({ error: 'Unauthorized' });
    return false;
  }
  if (!(await sessionAndPasswordStillValid(client, jwtUser))) {
    res.status(401).json({ error: 'Unauthorized' });
    return false;
  }
  if (!(await userIsAdmin(client, jwtUser.id))) {
    res.status(403).json({ error: 'Forbidden' });
    return false;
  }
  return true;
}

type GuideEventRow = {
  occurred_at: Date | string;
  event_type: string;
  page_route: string;
  section: string;
  element_type: string;
  element_id: string;
  element_text_short: string;
  search_query: string;
  entry_id: string;
  session_id: string;
  referrer_domain: string;
  referrer_path: string;
  device_type: string;
  country: string;
  ui_lang: string;
};

async function loadGuidePages(client: Client, filters: SqlFilter) {
  const views = await client.query(
    `SELECT coalesce(page_route, '') AS page_route,
            count(*)::int AS openings,
            count(DISTINCT coalesce(nullif(extra->>'user_pseudo_id', ''), session_id))::int AS visitors,
            max(occurred_at) AS last_opened
       FROM events
      WHERE section = 'guide'
        AND event_type = 'page_view'
        AND ${filters.scopeWhere}
      GROUP BY 1`,
    filters.scopeParams
  );
  const sources = await client.query(
    `SELECT coalesce(page_route, '') AS page_route,
            coalesce(referrer_domain, '') AS referrer_domain,
            coalesce(extra->>'referrer_path', '') AS referrer_path,
            count(*)::int AS n
       FROM events
      WHERE section = 'guide'
        AND event_type = 'page_view'
        AND ${filters.scopeWhere}
      GROUP BY 1, 2, 3`,
    filters.scopeParams
  );
  const clicks = await client.query(
    `SELECT coalesce(page_route, '') AS page_route,
            coalesce(element_id, '') AS element_id,
            count(*)::int AS n
       FROM events
      WHERE section = 'guide'
        AND event_type = 'click'
        AND element_type = 'guide_nav'
        AND ${filters.scopeWhere}
      GROUP BY 1, 2`,
    filters.scopeParams
  );
  const recent = await client.query(
    `SELECT occurred_at,
            coalesce(page_route, '') AS page_route,
            coalesce(referrer_domain, '') AS referrer_domain,
            coalesce(extra->>'referrer_path', '') AS referrer_path,
            coalesce(extra->>'user_pseudo_id', '') AS visitor_id,
            coalesce(device_type, '') AS device_type,
            coalesce(country, '') AS country
       FROM events
      WHERE section = 'guide'
        AND event_type = 'page_view'
        AND ${filters.scopeWhere}
      ORDER BY occurred_at DESC
      LIMIT 40`,
    filters.scopeParams
  );

  type Slot = {
    path: string;
    title: string;
    openings: number;
    visitors: number;
    last_opened: Date | string | null;
    sourcePairs: { label: string; n: number }[];
    destPairs: { label: string; n: number }[];
  };
  const slots = new Map<string, Slot>();
  for (const page of [...GUIDE_PAGES, ...GUIDE_PAGES_EN]) {
    slots.set(page.path, {
      path: page.path,
      title: page.title,
      openings: 0,
      visitors: 0,
      last_opened: null,
      sourcePairs: [],
      destPairs: [],
    });
  }
  const slotFor = (route: string): Slot => {
    const path = normalizePath(route);
    let slot = slots.get(path);
    if (!slot) {
      slot = {
        path,
        title: pageLabel(path),
        openings: 0,
        visitors: 0,
        last_opened: null,
        sourcePairs: [],
        destPairs: [],
      };
      slots.set(path, slot);
    }
    return slot;
  };
  for (const row of views.rows as { page_route: string; openings: number; visitors: number; last_opened: Date | string | null }[]) {
    const slot = slotFor(row.page_route);
    slot.openings += Number(row.openings) || 0;
    slot.visitors += Number(row.visitors) || 0;
    if (row.last_opened && (!slot.last_opened || new Date(row.last_opened).getTime() > new Date(slot.last_opened).getTime())) {
      slot.last_opened = row.last_opened;
    }
  }
  for (const row of sources.rows as { page_route: string; referrer_domain: string; referrer_path: string; n: number }[]) {
    slotFor(row.page_route).sourcePairs.push({
      label: classifySource(row.referrer_domain, row.referrer_path),
      n: Number(row.n) || 0,
    });
  }
  for (const row of clicks.rows as { page_route: string; element_id: string; n: number }[]) {
    slotFor(row.page_route).destPairs.push({
      label: classifyDestination(row.element_id),
      n: Number(row.n) || 0,
    });
  }

  const articles = [...slots.values()]
    .map((slot) => ({
      path: slot.path,
      title: slot.title,
      openings: slot.openings,
      visitors: slot.visitors,
      last_opened: slot.last_opened,
      sources: tallyCounts(slot.sourcePairs),
      next: tallyCounts(slot.destPairs),
    }))
    .sort((a, b) => b.openings - a.openings || a.path.localeCompare(b.path));

  return {
    articles,
    recent: (recent.rows as {
      occurred_at: Date | string;
      page_route: string;
      referrer_domain: string;
      referrer_path: string;
      visitor_id: string;
      device_type: string;
      country: string;
    }[]).map((row) => ({
      occurred_at: row.occurred_at,
      path: normalizePath(row.page_route),
      title: pageLabel(row.page_route),
      source: classifySource(row.referrer_domain, row.referrer_path),
      source_detail: sourceDetail(row.referrer_domain, row.referrer_path),
      visitor_id: isUuid(row.visitor_id) ? row.visitor_id : '',
      device_type: row.device_type,
      country: row.country,
    })),
  };
}

async function handleAnalytics(req: VercelRequest, res: VercelResponse) {
  if (req.method !== 'GET') return res.status(405).json({ error: 'Method not allowed' });

  if (!process.env.DATABASE_URL) return res.status(500).json({ error: 'Server misconfiguration' });

  const filters = parseAnalyticsFilters(req.query);
  const client = pgClient();
  try {
    await client.connect();
    if (!(await requireAdmin(req, res, client))) return;

    const visitorRaw = qstr(req.query, 'visitor');
    if (visitorRaw) {
      if (!isUuid(visitorRaw)) return res.status(400).json({ error: 'Unknown visitor' });
      const visitorParam = filters.scopeParams.length + 1;
      const pathRows = await client.query(
        `SELECT occurred_at,
                event_type,
                coalesce(page_route, '') AS page_route,
                coalesce(section, '') AS section,
                coalesce(element_type, '') AS element_type,
                coalesce(element_id, '') AS element_id,
                coalesce(element_text_short, '') AS element_text_short,
                coalesce(search_query, '') AS search_query,
                coalesce(entry_id, '') AS entry_id,
                session_id,
                coalesce(referrer_domain, '') AS referrer_domain,
                coalesce(extra->>'referrer_path', '') AS referrer_path,
                coalesce(device_type, '') AS device_type,
                coalesce(country, '') AS country,
                coalesce(extra->>'ui_lang', '') AS ui_lang
           FROM events
          WHERE session_id IN (
                  SELECT session_id FROM sessions WHERE user_pseudo_id = $${visitorParam}
                )
            AND ${filters.scopeWhere}
          ORDER BY occurred_at ASC
          LIMIT 300`,
        [...filters.scopeParams, visitorRaw]
      );
      return res.status(200).json({
        visitor: visitorRaw,
        path: pathRows.rows.map((row: GuideEventRow) => ({
          occurred_at: row.occurred_at,
          event_type: row.event_type,
          page_route: normalizePath(row.page_route),
          page_label: pageLabel(row.page_route),
          section: row.section,
          element_type: row.element_type,
          element_id: row.element_id,
          element_text_short: row.element_text_short,
          search_query: row.search_query,
          entry_id: row.entry_id,
          session_id: row.session_id,
          source: classifySource(row.referrer_domain, row.referrer_path),
          source_detail: sourceDetail(row.referrer_domain, row.referrer_path),
          device_type: row.device_type,
          country: row.country,
          ui_lang: row.ui_lang === 'en' || row.ui_lang === 'he' ? row.ui_lang : '',
        })),
      });
    }

    const volume = await client.query(
      `SELECT date_trunc('day', occurred_at)::date AS day,
              count(*) FILTER (WHERE event_type = 'page_view')::int AS page_view,
              count(*) FILTER (WHERE event_type = 'search')::int AS search,
              count(*) FILTER (WHERE event_type = 'click')::int AS click,
              count(*) FILTER (WHERE event_type NOT IN ('page_view', 'search', 'click'))::int AS other,
              count(*)::int AS total
         FROM events
        WHERE ${filters.eventWhere}
        GROUP BY 1
        ORDER BY 1`,
      filters.eventParams
    );

    let requestLog: { recorded_human: number; estimated_human: number; bot: number } | null = null;
    try {
      const rl = await client.query(
        `SELECT
            count(*) FILTER (WHERE NOT is_bot)::int AS recorded_human,
            coalesce(sum(1.0 / nullif(sample_rate, 0)) FILTER (WHERE NOT is_bot), 0)::int AS estimated_human,
            count(*) FILTER (WHERE is_bot)::int AS bot
           FROM request_log
          WHERE ${filters.dateWhere}`,
        filters.dateParams
      );
      requestLog = rl.rows[0] || null;
    } catch {
      requestLog = null;
    }

    const kpis = await client.query(
      `SELECT
          count(*) FILTER (WHERE event_type = 'page_view')::int AS page_view,
          count(*) FILTER (WHERE event_type = 'search')::int AS search,
          count(*) FILTER (WHERE event_type = 'click')::int AS click,
          count(DISTINCT session_id)::int AS unique_sessions,
          count(*)::int AS total
         FROM events
        WHERE ${filters.eventWhere}`,
      filters.eventParams
    );

    let signedIn = { signed_in_events: 0, anonymous_events: 0 };
    try {
      const si = await client.query(
        `SELECT
            count(*) FILTER (WHERE user_id IS NOT NULL)::int AS signed_in_events,
            count(*) FILTER (WHERE user_id IS NULL)::int AS anonymous_events
           FROM events
          WHERE ${filters.eventWhere}`,
        filters.eventParams
      );
      signedIn = si.rows[0] || signedIn;
    } catch {
      /* user_id column not present yet */
    }

    const cardClicks = await client.query(
      `WITH clicks AS (
          SELECT coalesce(entry_id, '') AS entry_id,
                 coalesce(element_type, '') AS element_type,
                 coalesce(max(element_text_short), '') AS element_text_short,
                 count(*)::int AS n
            FROM events
           WHERE event_type = 'click'
             AND nullif(entry_id, '') IS NOT NULL
             AND coalesce(element_type, '') NOT IN (${GLOSSARY_CROSSING_TYPES_SQL})
             AND ${filters.eventWhere}
           GROUP BY 1, 2
           ORDER BY n DESC
           LIMIT 30
        )
        SELECT c.entry_id,
               c.element_type,
               c.element_text_short,
               c.n,
               coalesce(nullif(d.display_name, ''), c.entry_id) AS display_name,
               substring(c.entry_id from '_([0-9]+)$') AS row
          FROM clicks c
          LEFT JOIN directory_entries d ON d.entry_id = c.entry_id
         ORDER BY c.n DESC`,
      filters.eventParams
    );

    const contactActions = await client.query(
      `WITH clicks AS (
          SELECT coalesce(entry_id, '') AS entry_id,
                 coalesce(element_type, '') AS element_type,
                 coalesce(element_id, '') AS element_id,
                 coalesce(max(element_text_short), '') AS element_text_short,
                 count(*)::int AS n
            FROM events
           WHERE event_type = 'click'
             AND element_type IN (${CONTACT_TYPES_SQL})
             AND ${filters.eventWhere}
           GROUP BY 1, 2, 3
           ORDER BY n DESC
           LIMIT 30
        )
        SELECT c.entry_id,
               c.element_type,
               c.element_id,
               c.element_text_short,
               c.n,
               coalesce(nullif(d.display_name, ''), '') AS display_name,
               substring(c.entry_id from '_([0-9]+)$') AS row
          FROM clicks c
          LEFT JOIN directory_entries d ON d.entry_id = c.entry_id
         ORDER BY c.n DESC`,
      filters.eventParams
    );

    const sectionNavClicks = await client.query(
      `SELECT coalesce(element_id, '') AS element_id,
              coalesce(element_type, '') AS element_type,
              count(*)::int AS n
         FROM events
        WHERE event_type = 'click'
          AND element_id ~ '${SECTION_NAV_RE}'
          AND ${filters.eventWhere}
        GROUP BY 1, 2
        ORDER BY n DESC
        LIMIT 20`,
      filters.eventParams
    );

    const chromeClicks = await client.query(
      `SELECT coalesce(element_id, '') AS element_id,
              coalesce(element_type, '') AS element_type,
              coalesce(max(element_text_short), '') AS element_text_short,
              count(*)::int AS n
         FROM events
        WHERE event_type = 'click'
          AND (entry_id IS NULL OR entry_id = '')
          AND element_type NOT IN (${CONTACT_TYPES_SQL})
          AND element_type NOT IN (${GLOSSARY_CROSSING_TYPES_SQL})
          AND coalesce(element_type, '') <> 'guide_nav'
          AND coalesce(section, '') <> 'guide'
          AND (element_id IS NULL OR element_id !~ '${SECTION_NAV_RE}')
          AND ${filters.eventWhere}
        GROUP BY 1, 2
        ORDER BY n DESC
        LIMIT 20`,
      filters.eventParams
    );

    const glossaryCrossings = await client.query(
      `WITH crossings AS (
          SELECT coalesce(element_type, '') AS element_type,
                 coalesce(search_query, '') AS term_key,
                 coalesce(entry_id, '') AS entry_id,
                 coalesce(max(element_text_short), '') AS element_text_short,
                 count(*)::int AS n
            FROM events
           WHERE event_type = 'click'
             AND element_type IN (${GLOSSARY_CROSSING_TYPES_SQL})
             AND ${filters.eventWhere}
           GROUP BY 1, 2, 3
           ORDER BY n DESC
           LIMIT 40
        )
        SELECT c.element_type,
               c.term_key,
               c.entry_id,
               c.element_text_short,
               c.n,
               coalesce(nullif(d.display_name, ''), '') AS display_name,
               substring(c.entry_id from '_([0-9]+)$') AS row
          FROM crossings c
          LEFT JOIN directory_entries d ON d.entry_id = c.entry_id
         ORDER BY c.n DESC`,
      filters.eventParams
    );

    const topSearches = await client.query(
      `SELECT search_query, count(*)::int AS n
         FROM events
        WHERE event_type = 'search'
          AND search_query IS NOT NULL
          AND ${filters.eventWhere}
        GROUP BY 1
        HAVING count(*) >= 3
        ORDER BY n DESC
        LIMIT 20`,
      filters.eventParams
    );

    const deepLinks = await client.query(
      `SELECT event_type, count(*)::int AS n
         FROM events
        WHERE ${filters.eventWhere}
          AND event_type IN (
            'search_link_copied', 'card_link_copied', 'section_link_copied',
            'search_link_opened', 'card_link_opened', 'section_link_opened'
          )
        GROUP BY 1
        ORDER BY n DESC`,
      filters.eventParams
    );

    const byDevice = await client.query(
      `SELECT coalesce(nullif(device_type, ''), '(unknown)') AS key, count(*)::int AS n
         FROM events
        WHERE ${filters.eventWhere}
        GROUP BY 1
        ORDER BY n DESC`,
      filters.eventParams
    );
    const byCountry = await client.query(
      `SELECT coalesce(nullif(country, ''), '(unknown)') AS key, count(*)::int AS n
         FROM events
        WHERE ${filters.eventWhere}
        GROUP BY 1
        ORDER BY n DESC
        LIMIT 20`,
      filters.eventParams
    );
    const bySection = await client.query(
      `SELECT coalesce(nullif(section, ''), '(none)') AS key, count(*)::int AS n
         FROM events
        WHERE ${filters.eventWhere}
        GROUP BY 1
        ORDER BY n DESC
        LIMIT 20`,
      filters.eventParams
    );
    const byUiLang = await client.query(
      `SELECT coalesce(nullif(extra->>'ui_lang', ''), '(not recorded)') AS key, count(*)::int AS n
         FROM events
        WHERE ${filters.eventWhere}
        GROUP BY 1
        ORDER BY n DESC`,
      filters.eventParams
    );
    const byShowAll = await client.query(
      `SELECT CASE
                WHEN extra->>'show_all_cards' = 'true' THEN 'yes'
                WHEN extra->>'show_all_cards' = 'false' THEN 'no'
                ELSE '(not recorded)'
              END AS key,
              count(*)::int AS n
         FROM events
        WHERE ${filters.eventWhere}
        GROUP BY 1
        ORDER BY n DESC`,
      filters.eventParams
    );

    const optionCountries = await client.query(
      `SELECT DISTINCT country AS key
         FROM events
        WHERE ${filters.dateWhere}
          AND country IS NOT NULL AND country <> ''
        ORDER BY 1
        LIMIT 80`,
      filters.dateParams
    );
    const optionSections = await client.query(
      `SELECT DISTINCT section AS key
         FROM events
        WHERE ${filters.dateWhere}
          AND section IS NOT NULL AND section <> ''
        ORDER BY 1
        LIMIT 80`,
      filters.dateParams
    );

    let optionUsers: { id: string; email: string; isAdmin: boolean }[] = [];
    try {
      const users = await client.query(
        `SELECT id::text AS id, email, is_admin AS "isAdmin"
           FROM users
          ORDER BY email
          LIMIT 200`
      );
      optionUsers = users.rows.map((r: { id: string; email: string; isAdmin?: boolean; is_admin?: boolean }) => ({
        id: String(r.id),
        email: String(r.email),
        isAdmin: Boolean(r.isAdmin ?? r.is_admin),
      }));
    } catch {
      optionUsers = [];
    }

    const recentUpdates = await client.query(
      `SELECT id::text, title, published_at
         FROM site_updates
        ORDER BY published_at DESC
        LIMIT 10`
    );

    const guidePages = await loadGuidePages(client, filters);

    return res.status(200).json({
      days: filters.days,
      from: filters.from,
      to: filters.to,
      filters: {
        eventType: filters.eventType,
        device: filters.device,
        audience: filters.audience,
        country: filters.country,
        section: filters.section,
        userId: filters.userId,
        excludeAdmins: filters.excludeAdmins,
        excludeUserIds: filters.excludeUserIds,
      },
      kpis: {
        page_view: kpis.rows[0]?.page_view ?? 0,
        search: kpis.rows[0]?.search ?? 0,
        click: kpis.rows[0]?.click ?? 0,
        unique_sessions: kpis.rows[0]?.unique_sessions ?? 0,
        total: kpis.rows[0]?.total ?? 0,
      },
      volume: volume.rows,
      guidePages,
      requestLog,
      cardClicks: cardClicks.rows,
      contactActions: contactActions.rows,
      sectionNavClicks: sectionNavClicks.rows,
      chromeClicks: chromeClicks.rows,
      glossaryCrossings: glossaryCrossings.rows,
      topSearches: topSearches.rows,
      deepLinks: deepLinks.rows,
      signedIn,
      byDevice: byDevice.rows,
      byCountry: byCountry.rows,
      bySection: bySection.rows,
      byUiLang: byUiLang.rows,
      byShowAll: byShowAll.rows,
      filterOptions: {
        countries: optionCountries.rows.map((r: { key: string }) => r.key),
        sections: optionSections.rows.map((r: { key: string }) => r.key),
        users: optionUsers,
      },
      recentUpdates: recentUpdates.rows,
    });
  } catch (err) {
    console.error('admin analytics error', err);
    return res.status(500).json({ error: 'Failed to load analytics' });
  } finally {
    await client.end().catch(() => {});
  }
}

async function accountBreakdowns(client: Client) {
  const accountCount = await client.query(
    `SELECT
        count(*)::int AS total,
        count(*) FILTER (WHERE email_verified_at IS NOT NULL)::int AS verified
       FROM users`
  );
  const byCountry = await client.query(
    `SELECT country AS key, count(*)::int AS n FROM users GROUP BY 1 ORDER BY n DESC LIMIT 20`
  );
  const byQualification = await client.query(
    `SELECT qualification AS key, count(*)::int AS n FROM users GROUP BY 1 ORDER BY n DESC`
  );
  const byOrganization = await client.query(
    `SELECT organization AS key, count(*)::int AS n FROM users GROUP BY 1 ORDER BY n DESC LIMIT 20`
  );
  const byFoundVia = await client.query(
    `SELECT found_via AS key, count(*)::int AS n FROM users GROUP BY 1 ORDER BY n DESC`
  );
  const byEmailPreference = await client.query(
    `SELECT email_preference AS key, count(*)::int AS n FROM users GROUP BY 1 ORDER BY n DESC`
  );
  return {
    total: accountCount.rows[0]?.total ?? 0,
    verified: accountCount.rows[0]?.verified ?? 0,
    byCountry: byCountry.rows,
    byQualification: byQualification.rows,
    byOrganization: byOrganization.rows,
    byFoundVia: byFoundVia.rows,
    byEmailPreference: byEmailPreference.rows,
  };
}

async function handleUsers(req: VercelRequest, res: VercelResponse) {
  if (req.method !== 'GET') return res.status(405).json({ error: 'Method not allowed' });
  if (!process.env.DATABASE_URL) return res.status(500).json({ error: 'Server misconfiguration' });

  const q = qstr(req.query, 'q').slice(0, 120);
  const sortRaw = qstr(req.query, 'sort');
  const dirRaw = qstr(req.query, 'dir').toLowerCase() === 'asc' ? 'ASC' : 'DESC';
  const sortCols: Record<string, string> = {
    created_at: 'created_at',
    last_access_at: 'last_access_at',
    email_verified_at: 'email_verified_at',
    email: 'email',
  };
  const sortCol = sortCols[sortRaw] || 'created_at';
  const nulls = sortCol === 'last_access_at' || sortCol === 'email_verified_at' ? ' NULLS LAST' : '';

  const client = pgClient();
  try {
    await client.connect();
    if (!(await requireAdmin(req, res, client))) return;

    const params: unknown[] = [];
    let where = '';
    if (q) {
      params.push(`%${q}%`);
      where = `WHERE (email ILIKE $1 OR organization ILIKE $1 OR title ILIKE $1 OR coalesce(city, '') ILIKE $1 OR country ILIKE $1 OR coalesce(license_number, '') ILIKE $1)`;
    }

    let rows;
    try {
      const result = await client.query(
        `SELECT ${ADMIN_USER_COLUMNS}
           FROM users
           ${where}
          ORDER BY ${sortCol} ${dirRaw}${nulls}, created_at DESC
          LIMIT 500`,
        params
      );
      rows = result.rows;
    } catch (err) {
      const code = (err as { code?: string }).code;
      if (code !== '42703') throw err;
      const result = await client.query(
        `SELECT ${USER_PUBLIC_COLUMNS}, created_at
           FROM users
           ${where}
          ORDER BY created_at ${dirRaw}
          LIMIT 500`,
        params
      );
      rows = result.rows;
    }

    const accounts = await accountBreakdowns(client);
    return res.status(200).json({
      users: rows.map((row: Record<string, unknown>) => adminUserFromRow(row)),
      accounts,
    });
  } catch (err) {
    console.error('admin users error', err);
    return res.status(500).json({ error: 'Failed to load users' });
  } finally {
    await client.end().catch(() => {});
  }
}

async function handleUpdates(req: VercelRequest, res: VercelResponse) {
  if (req.method !== 'POST') return res.status(405).json({ error: 'Method not allowed' });
  if (!originAllowed(req)) return res.status(403).json({ error: 'Forbidden' });

  const body = parseJsonBody(req);
  if (!body) return res.status(400).json({ error: 'Invalid JSON' });
  const title = typeof body.title === 'string' ? body.title.trim() : '';
  const text = typeof body.body === 'string' ? body.body.trim() : '';
  if (!title || !text) return res.status(400).json({ error: 'Title and body are required' });
  if (!process.env.DATABASE_URL) return res.status(500).json({ error: 'Server misconfiguration' });

  const jwtUser = await getAuthFromRequest(req);
  if (!jwtUser) return res.status(401).json({ error: 'Unauthorized' });

  const client = pgClient();
  try {
    await client.connect();
    if (!(await requireAdmin(req, res, client))) return;
    const inserted = await client.query(
      `INSERT INTO site_updates (title, body, published_by)
       VALUES ($1, $2, $3)
       RETURNING id::text, title, body, published_at`,
      [title.slice(0, 200), text.slice(0, 8000), jwtUser.id]
    );
    const update = inserted.rows[0];
    const queued = await enqueueImmediateEmails(client, update.id);
    const send = await processOutbox(client);
    return res.status(201).json({ update, queued, send });
  } catch (err) {
    console.error('admin updates error', err);
    return res.status(500).json({ error: 'Failed to publish update' });
  } finally {
    await client.end().catch(() => {});
  }
}

const QUESTION_STATUSES = ['open', 'answered', 'published', 'discarded'] as const;
type QuestionStatus = (typeof QUESTION_STATUSES)[number];

function isQuestionStatus(v: unknown): v is QuestionStatus {
  return typeof v === 'string' && (QUESTION_STATUSES as readonly string[]).includes(v);
}

function questionFromRow(row: Record<string, unknown>) {
  return {
    id: String(row.id),
    userId: String(row.user_id),
    askerEmail: String(row.asker_email || ''),
    question: String(row.question || ''),
    status: String(row.status || 'open'),
    adminNotes: row.admin_notes == null ? null : String(row.admin_notes),
    createdAt: row.created_at instanceof Date ? row.created_at.toISOString() : String(row.created_at || ''),
    updatedAt: row.updated_at instanceof Date ? row.updated_at.toISOString() : String(row.updated_at || ''),
  };
}

function faqFromRow(row: Record<string, unknown>) {
  return {
    id: String(row.id),
    question: String(row.question || ''),
    answer: String(row.answer || ''),
    sourceQuestionId: row.source_question_id == null ? null : String(row.source_question_id),
    sortOrder: Number(row.sort_order) || 0,
    published: Boolean(row.published),
    publishedAt:
      row.published_at instanceof Date ? row.published_at.toISOString() : row.published_at ? String(row.published_at) : null,
    publishedBy: row.published_by == null ? null : String(row.published_by),
    createdAt: row.created_at instanceof Date ? row.created_at.toISOString() : String(row.created_at || ''),
  };
}

async function handleQuestions(req: VercelRequest, res: VercelResponse) {
  if (req.method !== 'GET' && req.method !== 'PATCH') {
    return res.status(405).json({ error: 'Method not allowed' });
  }
  if (req.method === 'PATCH' && !originAllowed(req)) {
    return res.status(403).json({ error: 'Forbidden' });
  }
  if (!process.env.DATABASE_URL) return res.status(500).json({ error: 'Server misconfiguration' });

  const client = pgClient();
  try {
    await client.connect();
    if (!(await requireAdmin(req, res, client))) return;

    if (req.method === 'GET') {
      const statusRaw = qstr(req.query, 'status');
      const status = isQuestionStatus(statusRaw) ? statusRaw : '';
      const params: unknown[] = [];
      let where = '';
      if (status) {
        params.push(status);
        where = `WHERE q.status = $1`;
      }
      const { rows } = await client.query(
        `SELECT q.id::text, q.user_id::text, u.email AS asker_email, q.question, q.status,
                q.admin_notes, q.created_at, q.updated_at
           FROM user_questions q
           JOIN users u ON u.id = q.user_id
           ${where}
          ORDER BY q.created_at DESC
          LIMIT 200`,
        params
      );
      return res.status(200).json({ questions: rows.map((row: Record<string, unknown>) => questionFromRow(row)) });
    }

    const body = parseJsonBody(req);
    if (!body) return res.status(400).json({ error: 'Invalid JSON' });
    const id = typeof body.id === 'string' ? body.id.trim() : '';
    if (!isUuid(id)) return res.status(400).json({ error: 'Invalid id' });
    const status = isQuestionStatus(body.status) ? body.status : null;
    const notesRaw = typeof body.adminNotes === 'string' ? body.adminNotes.trim() : null;
    if (!status && notesRaw == null) {
      return res.status(400).json({ error: 'status or adminNotes is required' });
    }

    const { rows } = await client.query(
      `UPDATE user_questions
          SET status = COALESCE($2, status),
              admin_notes = COALESCE($3, admin_notes),
              updated_at = now()
        WHERE id = $1
        RETURNING id::text, user_id::text, question, status, admin_notes, created_at, updated_at`,
      [id, status, notesRaw]
    );
    if (!rows[0]) return res.status(404).json({ error: 'Not found' });
    const asker = await client.query(`SELECT email FROM users WHERE id = $1`, [rows[0].user_id]);
    return res.status(200).json({
      question: questionFromRow({ ...rows[0], asker_email: asker.rows[0]?.email || '' }),
    });
  } catch (err) {
    console.error('admin questions error', err);
    return res.status(500).json({ error: 'Failed to update questions' });
  } finally {
    await client.end().catch(() => {});
  }
}

async function handleFaq(req: VercelRequest, res: VercelResponse) {
  if (req.method !== 'GET' && req.method !== 'POST' && req.method !== 'PATCH') {
    return res.status(405).json({ error: 'Method not allowed' });
  }
  if ((req.method === 'POST' || req.method === 'PATCH') && !originAllowed(req)) {
    return res.status(403).json({ error: 'Forbidden' });
  }
  if (!process.env.DATABASE_URL) return res.status(500).json({ error: 'Server misconfiguration' });

  const jwtUser = await getAuthFromRequest(req);
  if (!jwtUser) return res.status(401).json({ error: 'Unauthorized' });

  const client = pgClient();
  try {
    await client.connect();
    if (!(await requireAdmin(req, res, client))) return;

    if (req.method === 'GET') {
      const { rows } = await client.query(
        `SELECT id::text, question, answer, source_question_id::text, sort_order,
                published, published_at, published_by::text, created_at
           FROM faq_items
          ORDER BY sort_order ASC, published_at ASC`
      );
      return res.status(200).json({ items: rows.map((row: Record<string, unknown>) => faqFromRow(row)) });
    }

    const body = parseJsonBody(req);
    if (!body) return res.status(400).json({ error: 'Invalid JSON' });

    if (req.method === 'POST') {
      const question = typeof body.question === 'string' ? body.question.trim() : '';
      const answer = typeof body.answer === 'string' ? body.answer.trim() : '';
      if (question.length < 3 || question.length > 500) {
        return res.status(400).json({ error: 'Question must be 3-500 characters' });
      }
      if (answer.length < 3 || answer.length > 8000) {
        return res.status(400).json({ error: 'Answer must be 3-8000 characters' });
      }
      const sourceId = typeof body.sourceQuestionId === 'string' ? body.sourceQuestionId.trim() : '';
      if (sourceId && !isUuid(sourceId)) return res.status(400).json({ error: 'Invalid sourceQuestionId' });

      const maxSort = await client.query(`SELECT coalesce(max(sort_order), 0)::int AS n FROM faq_items`);
      const sortOrder = Number(maxSort.rows[0]?.n) + 1;

      await client.query('BEGIN');
      try {
        const inserted = await client.query(
          `INSERT INTO faq_items (question, answer, source_question_id, sort_order, published_by)
           VALUES ($1, $2, $3, $4, $5)
           RETURNING id::text, question, answer, source_question_id::text, sort_order,
                     published, published_at, published_by::text, created_at`,
          [question, answer, sourceId || null, sortOrder, jwtUser.id]
        );
        if (sourceId) {
          await client.query(
            `UPDATE user_questions SET status = 'published', updated_at = now() WHERE id = $1`,
            [sourceId]
          );
        }
        await client.query('COMMIT');
        return res.status(201).json({ item: faqFromRow(inserted.rows[0]) });
      } catch (err) {
        await client.query('ROLLBACK').catch(() => {});
        throw err;
      }
    }

    const id = typeof body.id === 'string' ? body.id.trim() : '';
    if (!isUuid(id)) return res.status(400).json({ error: 'Invalid id' });
    const question = typeof body.question === 'string' ? body.question.trim() : null;
    const answer = typeof body.answer === 'string' ? body.answer.trim() : null;
    const published = typeof body.published === 'boolean' ? body.published : null;
    const sortOrder = typeof body.sortOrder === 'number' && Number.isFinite(body.sortOrder) ? Math.trunc(body.sortOrder) : null;
    if (question != null && (question.length < 3 || question.length > 500)) {
      return res.status(400).json({ error: 'Question must be 3-500 characters' });
    }
    if (answer != null && (answer.length < 3 || answer.length > 8000)) {
      return res.status(400).json({ error: 'Answer must be 3-8000 characters' });
    }
    if (question == null && answer == null && published == null && sortOrder == null) {
      return res.status(400).json({ error: 'Nothing to update' });
    }

    const { rows } = await client.query(
      `UPDATE faq_items
          SET question = COALESCE($2, question),
              answer = COALESCE($3, answer),
              published = COALESCE($4, published),
              sort_order = COALESCE($5, sort_order),
              published_at = CASE WHEN $4 = true THEN now() ELSE published_at END,
              updated_at = now()
        WHERE id = $1
        RETURNING id::text, question, answer, source_question_id::text, sort_order,
                  published, published_at, published_by::text, created_at`,
      [id, question, answer, published, sortOrder]
    );
    if (!rows[0]) return res.status(404).json({ error: 'Not found' });
    return res.status(200).json({ item: faqFromRow(rows[0]) });
  } catch (err) {
    console.error('admin faq error', err);
    return res.status(500).json({ error: 'Failed to update FAQ' });
  } finally {
    await client.end().catch(() => {});
  }
}

function parseCardId(raw: unknown): number | null {
  const s = typeof raw === 'number' && Number.isFinite(raw) ? String(Math.trunc(raw)) : typeof raw === 'string' ? raw.trim() : '';
  if (!/^\d+$/.test(s)) return null;
  const n = Number(s);
  if (!Number.isSafeInteger(n) || n < 1 || n > 2147483647) return null;
  return n;
}

function isoTime(value: unknown): string | null {
  if (value == null || value === '') return null;
  if (value instanceof Date) return value.toISOString();
  return String(value);
}

function directoryCardDetail(row: Record<string, unknown>) {
  return {
    id: Number(row.id),
    rowId: Number(row.row_id),
    cardKey: String(row.card_key || ''),
    publicFields: row.public_fields && typeof row.public_fields === 'object' ? row.public_fields : {},
    eligibility: row.eligibility && typeof row.eligibility === 'object' ? row.eligibility : {},
    sites: Array.isArray(row.sites) ? row.sites : [],
    indicators: row.indicators && typeof row.indicators === 'object' ? row.indicators : {},
    orgMembers: Array.isArray(row.org_members) ? row.org_members : [],
    indicatorsInstalled: row.indicators !== undefined,
    hidden: row.hidden === true,
    hiddenInstalled: Object.prototype.hasOwnProperty.call(row, 'hidden'),
    hasEligibility: hasEligibility(row.eligibility),
    translations: row.translations && typeof row.translations === 'object' && !Array.isArray(row.translations) ? row.translations : {},
    translationsInstalled: Object.prototype.hasOwnProperty.call(row, 'translations'),
    siteLanguages: Object.prototype.hasOwnProperty.call(row, 'site_languages')
      ? (row.site_languages && typeof row.site_languages === 'object' && !Array.isArray(row.site_languages) ? row.site_languages : {})
      : undefined,
    siteLanguagesInstalled: Object.prototype.hasOwnProperty.call(row, 'site_languages'),
    publicEditedAt: isoTime(row.public_edited_at),
    updatedAt: isoTime(row.updated_at),
  };
}

const SITE_LANGUAGE_ORDER = ['he', 'en', 'ar', 'ru', 'fr', 'am'];

function siteLanguageCodes(value: unknown): string[] {
  if (!value || typeof value !== 'object' || Array.isArray(value)) return [];
  const src = value as Record<string, unknown>;
  return SITE_LANGUAGE_ORDER.filter((code) => src[code] && typeof src[code] === 'object');
}

function directoryCardSummary(row: Record<string, unknown>) {
  const fields = row.public_fields && typeof row.public_fields === 'object' ? (row.public_fields as Record<string, unknown>) : {};
  return {
    id: Number(row.id),
    rowId: Number(row.row_id),
    org: String(fields.org || ''),
    svc: String(fields.svc || ''),
    hasEligibility: hasEligibility(row.eligibility),
    hidden: row.hidden === true,
    hiddenInstalled: Object.prototype.hasOwnProperty.call(row, 'hidden'),
    siteLanguages: Object.prototype.hasOwnProperty.call(row, 'site_languages') ? siteLanguageCodes(row.site_languages) : null,
    publicEditedAt: isoTime(row.public_edited_at),
  };
}

const DIRECTORY_CARD_COLUMNS =
  'id, card_key, row_id, public_fields, eligibility, sites, public_edited_at, updated_at';

/** Migration 077 adds directory_card_edits.indicators and card_org_links. */
async function indicatorsInstalled(client: Client): Promise<boolean> {
  const { rows } = await client.query(
    `SELECT 1 FROM information_schema.columns
      WHERE table_name = 'directory_card_edits' AND column_name = 'indicators'`
  );
  return rows.length > 0;
}

/** Migration 124 adds directory_card_edits.site_languages. */
async function siteLanguagesInstalled(client: Client): Promise<boolean> {
  const { rows } = await client.query(
    `SELECT 1 FROM information_schema.columns
      WHERE table_name = 'directory_card_edits' AND column_name = 'site_languages'`
  );
  return rows.length > 0;
}

/** Migration 112 adds directory_card_edits.translations. */
async function translationsInstalled(client: Client): Promise<boolean> {
  const { rows } = await client.query(
    `SELECT 1 FROM information_schema.columns
      WHERE table_name = 'directory_card_edits' AND column_name = 'translations'`
  );
  return rows.length > 0;
}

/** Migration 101 adds directory_card_edits.hidden. */
async function hiddenInstalled(client: Client): Promise<boolean> {
  const { rows } = await client.query(
    `SELECT 1 FROM information_schema.columns
      WHERE table_name = 'directory_card_edits' AND column_name = 'hidden'`
  );
  return rows.length > 0;
}

async function loadDirectoryCard(client: Client, id: number, withIndicators: boolean, withHidden: boolean, withTranslations: boolean, withSiteLanguages: boolean) {
  const { rows } = await client.query(
    `SELECT ${DIRECTORY_CARD_COLUMNS}${withIndicators ? ', indicators' : ''}${withHidden ? ', hidden' : ''}${withTranslations ? ', translations' : ''}${withSiteLanguages ? ', site_languages' : ''}
       FROM directory_card_edits
      WHERE id = $1`,
    [id]
  );
  const row = rows[0];
  if (!row) return null;
  if (!withIndicators) return row;
  const members = await client.query(
    `SELECT c.id, c.row_id, c.card_key, c.public_fields${withHidden ? ', c.hidden' : ''}
       FROM card_org_links l
       JOIN directory_card_edits c ON c.card_key = l.member_card_key
      WHERE l.org_card_key = $1
      ORDER BY l.sort_order, c.row_id, c.id`,
    [row.card_key]
  );
  row.org_members = members.rows.map((m) => {
    const fields = m.public_fields && typeof m.public_fields === 'object' ? m.public_fields : {};
    return {
      id: Number(m.id),
      rowId: Number(m.row_id),
      org: String(fields.org || ''),
      svc: String(fields.svc || ''),
      hidden: m.hidden === true,
    };
  });
  return row;
}

function parseMemberIds(raw: unknown, selfId: number): number[] {
  if (!Array.isArray(raw)) return [];
  const out: number[] = [];
  for (const item of raw) {
    const n = Number(item);
    if (!Number.isInteger(n) || n <= 0 || n === selfId || out.includes(n)) continue;
    out.push(n);
  }
  if (out.length > 60) throw new DirectoryCardError('יותר מדי כרטיסים משויכים לארגון');
  return out;
}

function missingSitesColumn(err: unknown): boolean {
  return Boolean(err && typeof err === 'object' && 'code' in err && (err as { code?: string }).code === '42703');
}

async function geocodeSiteQuery(query: string): Promise<{ lat: number; lng: number } | null> {
  const url = new URL('https://nominatim.openstreetmap.org/search');
  url.searchParams.set('q', query);
  url.searchParams.set('format', 'json');
  url.searchParams.set('limit', '1');
  url.searchParams.set('countrycodes', 'il');
  const response = await fetch(url, {
    headers: {
      'User-Agent': 'mental-health-services-directory/1.0 (https://nefesh-il.org; admin sites)',
      Accept: 'application/json',
    },
  });
  if (!response.ok) return null;
  const data = (await response.json()) as Array<{ lat?: string; lon?: string }>;
  const hit = Array.isArray(data) ? data[0] : null;
  if (!hit) return null;
  const lat = Number(hit.lat);
  const lng = Number(hit.lon);
  if (!Number.isFinite(lat) || !Number.isFinite(lng)) return null;
  return { lat, lng };
}

async function fillMissingSiteCoordinates(raw: unknown): Promise<unknown> {
  if (!Array.isArray(raw)) return raw;
  const out: unknown[] = [];
  for (const item of raw) {
    if (!item || typeof item !== 'object' || Array.isArray(item)) {
      out.push(item);
      continue;
    }
    const src = item as Record<string, unknown>;
    const lat = Number(src.lat);
    const lng = Number(src.lng);
    if (Number.isFinite(lat) && Number.isFinite(lng) && String(src.lat ?? '').trim() !== '' && String(src.lng ?? '').trim() !== '') {
      out.push(src);
      continue;
    }
    const query = String(src.address || src.label || '').trim();
    if (query.length < 2) {
      out.push(src);
      continue;
    }
    const hit = await geocodeSiteQuery(query);
    await new Promise((resolve) => setTimeout(resolve, 1100));
    out.push(hit ? { ...src, lat: hit.lat, lng: hit.lng } : src);
  }
  return out;
}

async function handleDirectory(req: VercelRequest, res: VercelResponse) {
  if (req.method !== 'GET' && req.method !== 'PATCH') {
    return res.status(405).json({ error: 'Method not allowed' });
  }
  if (!process.env.DATABASE_URL) return res.status(500).json({ error: 'Server misconfiguration' });

  const client = pgClient();
  try {
    await client.connect();
    if (!(await requireAdmin(req, res, client))) return;

    const withIndicators = await indicatorsInstalled(client);
    const withHidden = await hiddenInstalled(client);
    const withTranslations = await translationsInstalled(client);
    const withSiteLanguages = await siteLanguagesInstalled(client);

    if (req.method === 'GET') {
      const id = parseCardId(qstr(req.query, 'id'));
      if (qstr(req.query, 'id') && id == null) return res.status(400).json({ error: 'Invalid id' });
      if (id != null) {
        const card = await loadDirectoryCard(client, id, withIndicators, withHidden, withTranslations, withSiteLanguages);
        if (!card) return res.status(404).json({ error: 'הכרטיס לא נמצא' });
        return res.status(200).json({ card: directoryCardDetail(card) });
      }
      const { rows } = await client.query(
        `SELECT id, row_id, public_fields, eligibility, public_edited_at${withHidden ? ', hidden' : ''}${withSiteLanguages ? ', site_languages' : ''}
           FROM directory_card_edits
          ORDER BY row_id, id`
      );
      return res.status(200).json({
        siteLanguagesInstalled: withSiteLanguages,
        cards: rows.map((row) => directoryCardSummary(row)),
      });
    }

    const body = parseJsonBody(req);
    if (!body) return res.status(400).json({ error: 'Invalid JSON' });
    const id = parseCardId(body.id);
    if (id == null) return res.status(400).json({ error: 'Invalid id' });

    let publicFields;
    let eligibility;
    let sites;
    let indicators;
    let translations: Record<string, Record<string, string>> | undefined;
    let siteLanguages: Record<string, Record<string, string>> | undefined;
    let memberIds: number[] = [];
    try {
      publicFields = normalizePublicFields(body.publicFields);
      eligibility = normalizeEligibility(body.eligibility);
      sites = normalizeSites(await fillMissingSiteCoordinates(body.sites));
      indicators = normalizeIndicators(body.indicators);
      memberIds = indicators.whole_org ? parseMemberIds(body.orgMembers, id) : [];
      if (body.translations !== undefined) translations = normalizeTranslations(body.translations);
      if (body.siteLanguages !== undefined) siteLanguages = normalizeSiteLanguages(body.siteLanguages);
    } catch (err) {
      if (err instanceof DirectoryCardError) return res.status(400).json({ error: err.message });
      throw err;
    }

    const current = await loadDirectoryCard(client, id, withIndicators, withHidden, withTranslations, withSiteLanguages);
    if (!current) return res.status(404).json({ error: 'הכרטיס לא נמצא' });
    const publicChanged = !publicFieldsEqual(current.public_fields, publicFields);
    const translationsChanged = translations !== undefined && !translationsEqual(current.translations, translations);
    if (!withTranslations && translationsChanged && translations && Object.keys(translations).length) {
      return res.status(500).json({ error: 'עמודת התרגום עדיין לא הותקנה. הריצו את סקריפט 112.' });
    }
    const siteLanguagesChanged = siteLanguages !== undefined && !siteLanguagesEqual(current.site_languages, siteLanguages);
    if (!withSiteLanguages && siteLanguagesChanged && siteLanguages && Object.keys(siteLanguages).length) {
      return res.status(500).json({ error: 'עמודת שפות האתר עדיין לא הותקנה. הריצו את סקריפט 124.' });
    }
    const eligibilityChanged = !eligibilityEqual(current.eligibility, eligibility);
    const sitesChanged = !sitesEqual(current.sites, sites);
    const currentMemberIds = Array.isArray(current.org_members)
      ? current.org_members.map((m: { id: number }) => m.id)
      : [];
    // A save that does not send indicators (an older admin page) leaves them as they are.
    const indicatorsChanged =
      withIndicators &&
      body.indicators !== undefined &&
      (!indicatorsEqual(current.indicators, indicators) ||
        JSON.stringify(currentMemberIds) !== JSON.stringify(memberIds));
    if (!withIndicators && body.indicators && !indicatorsEqual({}, indicators)) {
      return res.status(500).json({ error: 'עמודת הסימונים עדיין לא הותקנה. הריצו את סקריפט 077.' });
    }
    // Hiding is not a change to the card's words, so public_edited_at stays put.
    const hiddenWanted = typeof body.hidden === 'boolean' ? body.hidden : null;
    if (hiddenWanted === true && !withHidden) {
      return res.status(500).json({ error: 'עמודת ההסתרה עדיין לא הותקנה. הריצו את סקריפט 101.' });
    }
    const hiddenChanged = withHidden && hiddenWanted != null && (current.hidden === true) !== hiddenWanted;
    if (!publicChanged && !eligibilityChanged && !sitesChanged && !indicatorsChanged && !hiddenChanged && !(withTranslations && translationsChanged) && !(withSiteLanguages && siteLanguagesChanged)) {
      return res.status(200).json({ card: directoryCardDetail(current) });
    }

    const jwtUser = await getAuthFromRequest(req);
    await client.query('BEGIN');
    try {
      await client.query(
        `UPDATE directory_card_edits
            SET public_fields = $2::jsonb,
                eligibility = $3::jsonb,
                sites = $4::jsonb,
                public_edited_at = CASE WHEN $5::boolean THEN now() ELSE public_edited_at END,
                updated_at = now(),
                updated_by = $6::uuid
          WHERE id = $1`,
        [id, JSON.stringify(publicFields), JSON.stringify(eligibility), JSON.stringify(sites), publicChanged || (withTranslations && translationsChanged) || (withSiteLanguages && siteLanguagesChanged), jwtUser ? jwtUser.id : null]
      );
      if (withTranslations && translations !== undefined && translationsChanged) {
        await client.query(`UPDATE directory_card_edits SET translations = $2::jsonb WHERE id = $1`, [
          id,
          JSON.stringify(translations),
        ]);
      }
      if (withSiteLanguages && siteLanguages !== undefined && siteLanguagesChanged) {
        await client.query(`UPDATE directory_card_edits SET site_languages = $2::jsonb WHERE id = $1`, [
          id,
          JSON.stringify(siteLanguages),
        ]);
      }
      if (withHidden && hiddenChanged) {
        await client.query(`UPDATE directory_card_edits SET hidden = $2 WHERE id = $1`, [id, hiddenWanted]);
      }
      if (withIndicators && indicatorsChanged) {
        await client.query(`UPDATE directory_card_edits SET indicators = $2::jsonb WHERE id = $1`, [
          id,
          JSON.stringify(indicators),
        ]);
        await client.query(`DELETE FROM card_org_links WHERE org_card_key = $1`, [current.card_key]);
        if (memberIds.length) {
          await client.query(
            `INSERT INTO card_org_links (org_card_key, member_card_key, sort_order)
             SELECT $1, c.card_key, m.ord - 1
               FROM unnest($2::int[]) WITH ORDINALITY AS m(id, ord)
               JOIN directory_card_edits c ON c.id = m.id
             ON CONFLICT (org_card_key, member_card_key) DO NOTHING`,
            [current.card_key, memberIds]
          );
        }
      }
      await client.query('COMMIT');
    } catch (err) {
      await client.query('ROLLBACK').catch(() => {});
      throw err;
    }
    const saved = await loadDirectoryCard(client, id, withIndicators, withHidden, withTranslations, withSiteLanguages);
    return res.status(200).json({ card: directoryCardDetail(saved) });
  } catch (err) {
    const code = err && typeof err === 'object' && 'code' in err ? String((err as { code?: string }).code) : '';
    if (code === '42P01') {
      return res.status(500).json({ error: 'טבלת הכרטיסים עדיין לא הותקנה. הריצו את סקריפט 045.' });
    }
    if (missingSitesColumn(err)) {
      return res.status(500).json({ error: 'עמודת המקומות עדיין לא הותקנה. הריצו את סקריפט 047.' });
    }
    console.error('admin directory error', err);
    const failed = req.method === 'GET' ? 'טעינת הכרטיסים נכשלה' : 'שמירת הכרטיס נכשלה';
    return res.status(500).json({ error: failed });
  } finally {
    await client.end().catch(() => {});
  }
}

export default async function handler(req: VercelRequest, res: VercelResponse) {
  setAuthCors(req, res);
  if (req.method === 'OPTIONS') return res.status(204).end();

  switch (resourceName(req)) {
    case 'analytics':
      return handleAnalytics(req, res);
    case 'users':
      return handleUsers(req, res);
    case 'updates':
      return handleUpdates(req, res);
    case 'questions':
      return handleQuestions(req, res);
    case 'faq':
      return handleFaq(req, res);
    case 'directory':
      return handleDirectory(req, res);
    case 'audit':
      return handleAudit(req, res);
    case 'verification':
      return handleVerification(req, res);
    case 'contacts':
      return handleContacts(req, res);
    case 'card-contacts':
      return handleCardContacts(req, res);
    case 'google-connect':
      return handleGoogleConnect(req, res);
    case 'google-callback':
      return handleGoogleCallback(req, res);
    case 'glossary-links':
      return handleGlossaryLinks(req, res);
    case 'searches':
      return handleSearches(req, res);
    case 'facilities':
      return handleAdminFacilities(req, res);
    default:
      return res.status(404).json({ error: 'Not found' });
  }
}
