/**
 * Search articles, and how a visit is described in admin analytics.
 * scripts/add_search_articles.js rewrites the lists below from the article HTML.
 * GUIDE_PAGES is the Hebrew catalog. GUIDE_PAGES_EN is the same articles in English.
 * Classification happens when the rows are read, so a new referrer can be named
 * without rewriting events already stored.
 */

export type GuidePage = { path: string; title: string };

export const GUIDE_PAGES: GuidePage[] = [
  { path: '/panic-attack-vs-heart-attack-what-to-do', title: 'התקף חרדה או התקף לב: איך מבדילים ומה עושים בזמן ההתקף' },
  { path: '/coping-with-ptsd-symptoms-treatment-where-to-turn', title: 'פוסט טראומה (PTSD): סימנים, סוגי טיפול ולמי פונים' },
  { path: '/family-member-addiction-guide', title: 'איך מתמודדים עם התמכרות של בן משפחה | מדריך למשפחות' },
  { path: '/coping-with-anxiety-after-war-israel', title: 'איך מתמודדים עם חרדה לאחר מלחמה: מדריך למי שמרגיש שלא חוזר לעצמו ולמי פונים' },
  { path: '/coping-with-grief-and-loss', title: 'איך מתמודדים עם אבל ואובדן: מתי הכאב נורמלי ומתי כדאי לפנות לעזרה' },
  { path: '/gaslighting-guide-israel', title: 'גזלייטינג: איך מזהים מניפולציה רגשית ואיפה מקבלים עזרה' },
  { path: '/how-to-recognize-mental-crisis-family-member-what-to-do', title: 'איך מזהים משבר נפשי אצל בן משפחה ומה עושים עכשיו: מדריך למשפחות' },
  { path: '/how-to-support-family-member-with-depression', title: 'איך תומכים בבן משפחה עם דיכאון: מדריך למשפחות ולחברים' },
  { path: '/coping-with-suicidal-thoughts-where-to-turn', title: 'איך מתמודדים עם מחשבות אובדניות: מה עושים עכשיו ולמי פונים' },
  { path: '/postpartum-depression-guide', title: 'איך מתמודדים עם דיכאון אחרי לידה: סימנים, מתי לפנות לעזרה ולמי פונים' },
  { path: '/insomnia-sleep-problems-mental-health', title: 'איך מתמודדים עם בעיות שינה ונדודי שינה: מתי זו בעיה נפשית ולמי פונים' },
  { path: '/how-to-support-family-member-with-anxiety', title: 'איך תומכים בבן משפחה עם חרדה: מה אומרים, מה לא אומרים ואיך עוזרים לו לפנות לטיפול' },
  { path: '/coping-with-ocd-signs-treatment-where-to-turn', title: 'איך מתמודדים עם הפרעה טורדנית כפייתית (OCD): סימנים, סוגי טיפול ולמי פונים' },
  { path: '/psychologist-psychiatrist-difference-israel', title: 'פסיכולוג או פסיכיאטר: מה ההבדל ולמי לפנות' },
  { path: '/helping-child-teen-emotional-distress-israel', title: 'איך עוזרים לילד או לנער במצוקה נפשית: סימנים, מה אומרים ולמי פונים' },
  { path: '/coping-with-panic-attacks-treatment-guide', title: 'איך מתמודדים עם התקפי פאניקה: מה עושים וסוגי טיפול' },
  { path: '/coping-with-social-anxiety-guide', title: 'חרדה חברתית: סימנים, טיפול ולמי פונים' },
  { path: '/eating-disorders-signs-treatment-where-to-turn', title: 'איך מתמודדים עם הפרעת אכילה: סימנים, סוגי טיפול ולמי פונים' },
  { path: '/dopamine-and-mood-explained', title: 'דופמין ומצב רוח: מה זה אומר ומתי פונים לעזרה' },
  { path: '/hmo-vs-private-mental-health-treatment-israel', title: 'קופת חולים מול טיפול פרטי בבריאות הנפש: איך בוחרים, מה עולה ומה אפשר לקבל בהחזר' },
  { path: '/psychiatrist-vs-psychologist-vs-social-worker', title: 'הבדלים בין פסיכיאטר, פסיכולוג ועובד סוציאלי: למי פונים קודם' },
  { path: '/defense-ministry-rehabilitation-mental-injury-guide', title: 'איך מקבלים סיוע מאגף השיקום במשרד הביטחון בגלל פגיעה נפשית: מדריך צעד אחר צעד' },
  { path: '/where-to-find-couples-therapy', title: 'איפה אני יכול למצוא טיפול זוגי במטרה לשפר את הקשר שלי?' },
  { path: '/family-member-refuses-mental-health-treatment', title: 'בן משפחה מסרב לטיפול נפשי: מה אפשר לעשות, מתי שוקלים אשפוז כפוי ולמי פונים' },
];

export const GUIDE_PAGES_EN: GuidePage[] = [
  { path: '/en/coping-with-anxiety-after-war-israel', title: 'Anxiety after war: when you do not feel like yourself, and where to turn' },
  { path: '/en/coping-with-grief-and-loss', title: 'Grief and loss: when the pain is expected, and when to get help' },
  { path: '/en/coping-with-ocd-signs-treatment-where-to-turn', title: 'OCD: signs, treatment, and where to turn' },
  { path: '/en/coping-with-panic-attacks-treatment-guide', title: 'Panic attacks: what to do, and kinds of treatment' },
  { path: '/en/coping-with-ptsd-symptoms-treatment-where-to-turn', title: 'PTSD: signs, treatment, and where to turn' },
  { path: '/en/coping-with-social-anxiety-guide', title: 'Social anxiety: signs, treatment, and where to turn' },
  { path: '/en/coping-with-suicidal-thoughts-where-to-turn', title: 'Suicidal thoughts: what to do now, and where to turn' },
  { path: '/en/dopamine-and-mood-explained', title: 'Dopamine and mood: what it means, and when to get help' },
  { path: '/en/eating-disorders-signs-treatment-where-to-turn', title: 'Eating disorders: signs, treatment, and where to turn' },
  { path: '/en/family-member-addiction-guide', title: 'When a family member has an addiction' },
  { path: '/en/gaslighting-guide-israel', title: 'Gaslighting: how to recognize emotional manipulation, and where to get help' },
  { path: '/en/helping-child-teen-emotional-distress-israel', title: 'How to help a child or teenager in emotional distress' },
  { path: '/en/how-to-recognize-mental-crisis-family-member-what-to-do', title: 'How to recognize a mental-health crisis in the family, and what to do now' },
  { path: '/en/how-to-support-family-member-with-anxiety', title: 'How to support a family member with anxiety' },
  { path: '/en/how-to-support-family-member-with-depression', title: 'How to support a family member with depression' },
  { path: '/en/insomnia-sleep-problems-mental-health', title: 'Sleep problems and insomnia: when it is a mental-health problem, and where to turn' },
  { path: '/en/panic-attack-vs-heart-attack-what-to-do', title: 'A panic attack or a heart attack: how to tell them apart' },
  { path: '/en/postpartum-depression-guide', title: 'Postpartum depression: signs, when to get help, and where to turn' },
  { path: '/en/psychologist-psychiatrist-difference-israel', title: 'Psychologist or psychiatrist: the difference, and who to see' },
  { path: '/en/hmo-vs-private-mental-health-treatment-israel', title: 'Health fund or private mental-health treatment: how to choose, what it costs, and what can be reimbursed' },
  { path: '/en/psychiatrist-vs-psychologist-vs-social-worker', title: 'Psychiatrist, psychologist, and social worker: the differences, and who to see first' },
  { path: '/en/defense-ministry-rehabilitation-mental-injury-guide', title: 'How to get help from the Rehabilitation Department at the Ministry of Defense for a mental injury: a step-by-step guide' },
  { path: '/en/where-to-find-couples-therapy', title: 'Where can I find couples therapy in order to improve my relationship?' },
  { path: '/en/family-member-refuses-mental-health-treatment', title: 'A family member refuses mental-health treatment: what you can do, when involuntary hospitalization is considered, and where to turn' },
];

const GUIDE_BY_PATH = new Map([...GUIDE_PAGES, ...GUIDE_PAGES_EN].map((page) => [page.path, page]));

/** Pathname only: no query, no hash, no trailing slash, no .html. */
export function normalizePath(raw: string | null | undefined): string {
  let path = String(raw || '').trim();
  if (!path) return '/';
  const hash = path.indexOf('#');
  if (hash >= 0) path = path.slice(0, hash);
  const query = path.indexOf('?');
  if (query >= 0) path = path.slice(0, query);
  if (!path.startsWith('/')) path = `/${path}`;
  if (path.length > 1 && path.endsWith('/')) path = path.slice(0, -1);
  if (path.endsWith('.html')) path = path.slice(0, -'.html'.length) || '/';
  if (path === '/index') return '/';
  return path || '/';
}

export function guideByPath(raw: string | null | undefined): GuidePage | null {
  return GUIDE_BY_PATH.get(normalizePath(raw)) || null;
}

export function isGuidePath(raw: string | null | undefined): boolean {
  return guideByPath(raw) != null;
}

/** Title of a search article, or the path of any other page on the site. */
export function pageLabel(route: string | null | undefined): string {
  const path = normalizePath(route);
  const guide = guideByPath(path);
  if (guide) return guide.title;
  return path;
}

function bareHost(domain: string | null | undefined): string {
  return String(domain || '')
    .trim()
    .toLowerCase()
    .replace(/\.$/, '')
    .replace(/^www\./, '');
}

function isOwnHost(host: string): boolean {
  return (
    host === 'nefesh-il.org' ||
    host === 'localhost' ||
    host === '127.0.0.1' ||
    host === '[::1]' ||
    host.endsWith('.vercel.app')
  );
}

function isGoogleHost(host: string): boolean {
  if (host === 'gemini.google.com' || host.endsWith('.gemini.google.com')) return false;
  return host === 'google.com' || host.endsWith('.google.com') || host.startsWith('google.');
}

/**
 * Where a page view came from. An empty referrer stays "unknown";
 * a host we do not name is shown as itself.
 */
export function classifySource(domain: string | null | undefined, path: string | null | undefined): string {
  const host = bareHost(domain);
  if (!host) return 'unknown';
  if (host === 'gemini.google.com' || host.endsWith('.gemini.google.com')) return 'Gemini';
  if (isGoogleHost(host)) return 'Google';
  if (host === 'bing.com' || host.endsWith('.bing.com')) return 'Bing';
  if (host === 'duckduckgo.com' || host.endsWith('.duckduckgo.com')) return 'DuckDuckGo';
  if (host === 'chatgpt.com' || host.endsWith('.chatgpt.com') || host === 'chat.openai.com') return 'ChatGPT';
  if (host === 'perplexity.ai' || host.endsWith('.perplexity.ai')) return 'Perplexity';
  if (host === 'claude.ai' || host.endsWith('.claude.ai')) return 'Claude';
  if (host === 'copilot.microsoft.com' || host.endsWith('.copilot.microsoft.com')) return 'Copilot';
  if (host === 'you.com' || host.endsWith('.you.com')) return 'You.com';
  if (isOwnHost(host)) {
    return isGuidePath(path) ? 'another article' : 'the directory';
  }
  return host;
}

/** A short hint for "another article" (its title) or "the directory" (its path). */
export function sourceDetail(domain: string | null | undefined, path: string | null | undefined): string {
  const label = classifySource(domain, path);
  if (label === 'another article') return pageLabel(path);
  if (label === 'the directory') return normalizePath(path);
  return '';
}

export type NextStep = 'another article' | 'the directory' | 'outside';

/** Where a link click on an article went. elementId is a path, or a host when the link leaves the site. */
export function classifyDestination(elementId: string | null | undefined): NextStep {
  const id = String(elementId || '').trim();
  if (!id.startsWith('/')) return 'outside';
  return isGuidePath(id) ? 'another article' : 'the directory';
}

export function tallyCounts(pairs: { label: string; n: number }[]): { label: string; n: number }[] {
  const map = new Map<string, number>();
  for (const pair of pairs) {
    const n = Number(pair.n) || 0;
    if (!pair.label || n <= 0) continue;
    map.set(pair.label, (map.get(pair.label) || 0) + n);
  }
  return [...map.entries()]
    .map(([label, n]) => ({ label, n }))
    .sort((a, b) => b.n - a.n || a.label.localeCompare(b.label));
}
