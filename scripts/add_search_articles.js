#!/usr/bin/env node
/**
 * Registers search articles for the admin visit report.
 *
 * A Hebrew search article is a root HTML file. An English one is the same
 * slug under en/. Scaup's pages carry scaup-article. Pages already wired
 * carry /article-analytics.js. Either mark is enough, so a new page is found
 * before it has the script, and an older page stays listed after the markup
 * changes. index.html, the admin, and the other app pages have neither mark
 * and are left alone. en/index.html is not created: /en stays the directory.
 *
 * The script tag is inserted when it is missing. Hebrew pages are written to
 * GUIDE_PAGES and English pages to GUIDE_PAGES_EN in lib/guide-pages.ts.
 * The stored title is the document <title>, without a trailing " - נפש"
 * brand suffix. A title already stored is replaced when the document title
 * changes. A page whose HTML file is gone is dropped from its own list.
 *
 *   node scripts/add_search_articles.js           write
 *   node scripts/add_search_articles.js --check   exit 1 if a write is needed
 *
 * The site build runs the write. A page that arrives in a commit is registered
 * on the next deploy, including the visit script in the HTML that deploy serves.
 */
const fs = require('fs');
const path = require('path');

const ROOT = path.join(__dirname, '..');
const CATALOG = path.join(ROOT, 'lib', 'guide-pages.ts');
const SCRIPT = '<script src="/article-analytics.js"></script>';
const BRAND_SUFFIX = /(?:\s+[-|]\s+נפש)\s*$/;

function unescapeTs(s) {
  return s.replace(/\\'/g, "'").replace(/\\\\/g, '\\');
}

function tsString(s) {
  return `'${s.replace(/\\/g, '\\\\').replace(/'/g, "\\'")}'`;
}

function decodeEntities(s) {
  return s
    .replace(/&amp;/g, '&')
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/&quot;/g, '"')
    .replace(/&#39;|&apos;/g, "'")
    .replace(/&#(\d+);/g, (_, n) => String.fromCodePoint(Number(n)))
    .replace(/&#x([0-9a-f]+);/gi, (_, n) => String.fromCodePoint(parseInt(n, 16)));
}

function documentTitle(html) {
  const m = html.match(/<title>([^<]*)<\/title>/i);
  if (!m) return '';
  return decodeEntities(m[1]).replace(/\s+/g, ' ').trim().replace(BRAND_SUFFIX, '');
}

function newlineOf(text) {
  return text.includes('\r\n') ? '\r\n' : '\n';
}

function withScript(html) {
  if (html.includes('/article-analytics.js')) return html;
  const nl = newlineOf(html);
  const close = html.lastIndexOf('</body>');
  const tag = SCRIPT + nl;
  if (close === -1) return html.replace(/\s*$/, nl) + tag;
  const head = html.slice(0, close).replace(/\s*$/, nl);
  return head + tag + html.slice(close);
}

function exportPattern(name) {
  return new RegExp(`export const ${name}: GuidePage\\[\\] = \\[([\\s\\S]*?)\\];`);
}

function parseList(body, label) {
  const pages = [];
  const re = /\{\s*path:\s*'((?:\\'|[^'])*)',\s*title:\s*'((?:\\'|[^'])*)'\s*\}/g;
  let m;
  while ((m = re.exec(body))) {
    pages.push({ path: unescapeTs(m[1]), title: unescapeTs(m[2]) });
  }
  const declared = (body.match(/\{\s*path:\s*'/g) || []).length;
  if (declared !== pages.length) {
    throw new Error(`${label} has ${declared} path entries and ${pages.length} parsed`);
  }
  return pages;
}

function parseNamed(src, name) {
  const m = src.match(exportPattern(name));
  if (!m) throw new Error(`${name} array not found in lib/guide-pages.ts`);
  return parseList(m[1], name);
}

function renderNamed(name, pages) {
  const lines = pages.map((p) => `  { path: ${tsString(p.path)}, title: ${tsString(p.title)} },`);
  const body = lines.length ? `\n${lines.join('\n')}\n` : '';
  return `export const ${name}: GuidePage[] = [${body}];`;
}

function replaceNamed(src, name, pages) {
  const pattern = exportPattern(name);
  if (!pattern.test(src)) throw new Error(`${name} array not found in lib/guide-pages.ts`);
  return src.replace(pattern, renderNamed(name, pages));
}

function mergeList(catalog, found) {
  const byPath = new Map(catalog.map((p) => [p.path, p]));
  const foundPaths = new Set(found.map((p) => p.path));
  const removed = catalog.filter((p) => !foundPaths.has(p.path));
  const kept = catalog
    .filter((p) => foundPaths.has(p.path))
    .map((p) => {
      const fresh = found.find((f) => f.path === p.path);
      return { path: p.path, title: fresh.title };
    });
  const added = found
    .filter((p) => !byPath.has(p.path))
    .sort((a, b) => a.path.localeCompare(b.path));
  const retitled = kept.filter((p) => byPath.get(p.path).title !== p.title);
  return { pages: kept.concat(added), added, removed, retitled };
}

function isArticle(html) {
  return html.includes('scaup-article') || html.includes('/article-analytics.js');
}

function scanArticles(dir, pathFor) {
  if (!fs.existsSync(dir)) return { found: [], htmlWrites: [] };
  const found = [];
  const htmlWrites = [];
  for (const name of fs.readdirSync(dir)) {
    if (!name.endsWith('.html')) continue;
    const full = path.join(dir, name);
    if (!fs.statSync(full).isFile()) continue;
    const html = fs.readFileSync(full, 'utf8');
    if (!isArticle(html)) continue;
    const title = documentTitle(html);
    const label = path.relative(ROOT, full);
    if (!title) throw new Error(`${label} has no <title>`);
    const nextHtml = withScript(html);
    if (nextHtml !== html) htmlWrites.push({ full, name: label, html: nextHtml });
    found.push({ path: pathFor(name), title });
  }
  return { found, htmlWrites };
}

function collect() {
  const catalogSrc = fs.readFileSync(CATALOG, 'utf8');
  const hebrew = scanArticles(ROOT, (name) => `/${name.slice(0, -'.html'.length)}`);
  const english = scanArticles(path.join(ROOT, 'en'), (name) => `/en/${name.slice(0, -'.html'.length)}`);
  const he = mergeList(parseNamed(catalogSrc, 'GUIDE_PAGES'), hebrew.found);
  let nextSrc = replaceNamed(catalogSrc, 'GUIDE_PAGES', he.pages);
  const en = mergeList(parseNamed(nextSrc, 'GUIDE_PAGES_EN'), english.found);
  nextSrc = replaceNamed(nextSrc, 'GUIDE_PAGES_EN', en.pages);

  return {
    nextSrc,
    catalogChanged: nextSrc !== catalogSrc,
    htmlWrites: hebrew.htmlWrites.concat(english.htmlWrites),
    added: he.added.concat(en.added),
    removed: he.removed.concat(en.removed),
    retitled: he.retitled.concat(en.retitled),
  };
}

function main() {
  const check = process.argv.includes('--check');
  const plan = collect();
  const pending = plan.catalogChanged || plan.htmlWrites.length > 0;

  if (!pending) {
    console.log('Search articles already registered.');
    return;
  }

  const lines = [];
  for (const page of plan.added) lines.push(`add ${page.path}`);
  for (const page of plan.retitled) lines.push(`title ${page.path}`);
  for (const page of plan.removed) lines.push(`remove ${page.path}`);
  for (const file of plan.htmlWrites) lines.push(`script ${file.name}`);

  if (check) {
    console.error('Search articles are not registered:');
    for (const line of lines) console.error(`  ${line}`);
    process.exit(1);
  }

  for (const file of plan.htmlWrites) fs.writeFileSync(file.full, file.html);
  if (plan.catalogChanged) fs.writeFileSync(CATALOG, plan.nextSrc);
  for (const line of lines) console.log(line);
}

main();
