import type { VercelRequest, VercelResponse } from '@vercel/node';
import { InputError, withAdmin } from './admin-internal';
import { parseJsonBody } from './auth';

/**
 * /api/admin/searches: one-off searches waiting for a decision, and the searches kept after
 * 90 days (scripts/197_search_history.sql). No visitor details are returned.
 */
export async function handleSearches(req: VercelRequest, res: VercelResponse) {
  if (!['GET', 'POST'].includes(req.method || '')) return res.status(405).json({ error: 'Method not allowed' });
  return withAdmin(req, res, '197', async (client) => {
    if (req.method === 'GET') {
      const review = await client.query(
        `SELECT search_query,
                count(DISTINCT session_id)::int AS visits,
                coalesce(max(results_count) = 0, false) AS no_result,
                to_char((min(occurred_at) + interval '90 days') AT TIME ZONE 'Asia/Jerusalem', 'YYYY-MM-DD') AS deleted_on
           FROM search_history_candidates c
          WHERE NOT EXISTS (SELECT 1 FROM search_history_approved a WHERE a.search_query = c.search_query)
            AND NOT EXISTS (SELECT 1 FROM search_history h WHERE h.search_query = c.search_query)
          GROUP BY 1
         HAVING count(DISTINCT visitor) = 1
          ORDER BY min(occurred_at)
          LIMIT 500`
      );
      const history = await client.query(
        `SELECT h.search_query,
                sum(h.visits)::int AS visits,
                sum(h.visits_no_result)::int AS visits_no_result,
                to_char(min(h.month), 'YYYY-MM') AS first_month,
                to_char(max(h.month), 'YYYY-MM') AS last_month,
                coalesce((
                  SELECT jsonb_agg(jsonb_build_object(
                           'name', coalesce(nullif(d.display_name, ''), k.entry_id),
                           'visits', k.visits) ORDER BY k.visits DESC, k.entry_id)
                    FROM search_history_clicks k
                    LEFT JOIN directory_entries d ON d.entry_id = k.entry_id
                   WHERE k.search_query = h.search_query
                ), '[]'::jsonb) AS clicks
           FROM search_history h
          GROUP BY h.search_query
          ORDER BY 2 DESC, 1
          LIMIT 2000`
      );
      const settings = await client.query(
        `SELECT to_char(starts_at AT TIME ZONE 'Asia/Jerusalem', 'YYYY-MM-DD') AS starts_on FROM search_history_settings`
      );
      return res.status(200).json({
        startsOn: settings.rows[0]?.starts_on ?? null,
        review: review.rows.map((r) => ({
          query: r.search_query,
          visits: r.visits,
          noResult: r.no_result,
          deletedOn: r.deleted_on,
        })),
        history: history.rows.map((r) => ({
          query: r.search_query,
          visits: r.visits,
          visitsNoResult: r.visits_no_result,
          firstMonth: r.first_month,
          lastMonth: r.last_month,
          clicks: r.clicks,
        })),
      });
    }

    const body = parseJsonBody(req);
    const query = typeof body?.query === 'string' ? body.query.slice(0, 200) : '';
    if (!query.trim()) throw new InputError('חסר טקסט חיפוש');

    if (body?.action === 'keep') {
      const saved = await client.query(
        `INSERT INTO search_history_approved (search_query)
         SELECT DISTINCT search_query FROM search_history_candidates WHERE search_query = normalize_search_query($1)
         ON CONFLICT (search_query) DO UPDATE SET search_query = EXCLUDED.search_query
         RETURNING search_query`,
        [query]
      );
      if (!saved.rows[0]) return res.status(404).json({ error: 'החיפוש כבר נמחק' });
      return res.status(200).json({ ok: true });
    }

    if (body?.action === 'delete') {
      await client.query('BEGIN');
      try {
        for (const table of ['search_history', 'search_history_clicks', 'search_history_approved']) {
          await client.query(`DELETE FROM ${table} WHERE search_query = normalize_search_query($1)`, [query]);
        }
        await client.query(
          `DELETE FROM search_query_monthly WHERE normalize_search_query(search_query) = normalize_search_query($1)`,
          [query]
        );
        await client.query(
          `UPDATE events SET search_query = NULL, results_count = NULL
            WHERE event_type = 'search'
              AND search_query IS NOT NULL
              AND normalize_search_query(search_query) = normalize_search_query($1)`,
          [query]
        );
        await client.query(
          `UPDATE events SET search_query = NULL, element_text_short = NULL
            WHERE (event_type IN ('search_link_copied', 'search_link_opened')
                   OR element_type IN ('search_link_copied', 'search_link_opened'))
              AND search_query IS NOT NULL
              AND normalize_search_query(search_query) = normalize_search_query($1)`,
          [query]
        );
        await client.query('COMMIT');
      } catch (err) {
        await client.query('ROLLBACK').catch(() => {});
        throw err;
      }
      return res.status(200).json({ ok: true });
    }
    throw new InputError('פעולה לא מוכרת');
  });
}
