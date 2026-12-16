#!/usr/bin/env node
/**
 * Registers search articles for the admin visit report.
 *
 * A search article is a root HTML file. Scaup's pages carry scaup-article.
 * Pages already wired carry /article-analytics.js. Either mark is enough, so a
 * new page is found before it has the script, and an older page stays listed
 * after the markup changes. index.html, the admin, and the other app pages
 * have neither mark and are left alone.
 *
 * The script tag is inserted when it is missing, and the page is appended to
 * lib/guide-pages.ts. The stored title is the document <title>, without a
 * trailing " - נפש" brand suffix. A title already stored is replaced when the
 * document title changes. A page whose HTML file is gone is dropped.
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

function parseCatalog(src) {
  const pages = [];
  const re = /\{\s*path:\s*'((?:\\'|[^'])*)',\s*title:\s*'((?:\\'|[^'])*)'\s*\}/g;
  let m;
  while ((m = re.exec(src))) {
    pages.push({ path: unescapeTs(m[1]), title: unescapeTs(m[2]) });
  }
  const declared = (src.match(/\{\s*path:\s*'/g) || []).length;
  if (declared !== pages.length) {
    throw new Error(`guide-pages.ts has ${declared} path entries and ${pages.length} parsed`);
  }
  return pages;
}

function renderCatalog(pages) {
  const lines = pages.map((p) => `  { path: ${tsString(p.path)}, title: ${tsString(p.title)} },`);
  const body = lines.length ? `\n${lines.join('\n')}\n` : '';
  return `export const GUIDE_PAGES: GuidePage[] = [${body}];`;
}

function replaceCatalog(src, pages) {
  const next = renderCatalog(pages);
  if (!/export const GUIDE_PAGES: GuidePage\[\] = \[[\s\S]*?\];/.test(src)) {
    throw new Error('GUIDE_PAGES array not found in lib/guide-pages.ts');
  }
  return src.replace(/export const GUIDE_PAGES: GuidePage\[\] = \[[\s\S]*?\];/, next);
}

function isArticle(html) {
  return html.includes('scaup-article') || html.includes('/article-analytics.js');
}

function collect() {
  const catalogSrc = fs.readFileSync(CATALOG, 'utf8');
  const catalog = parseCatalog(catalogSrc);
  const byPath = new Map(catalog.map((p) => [p.path, p]));
  const files = fs.readdirSync(ROOT).filter((name) => name.endsWith('.html'));
  const found = [];
  const htmlWrites = [];

  for (const name of files) {
    const full = path.join(ROOT, name);
    const html = fs.readFileSync(full, 'utf8');
    const pagePath = `/${name.slice(0, -'.html'.length)}`;
    if (!isArticle(html) && !byPath.has(pagePath)) continue;
    if (!isArticle(html)) continue;
    const title = documentTitle(html);
    if (!title) throw new Error(`${name} has no <title>`);
    const nextHtml = withScript(html);
    if (nextHtml !== html) htmlWrites.push({ full, name, html: nextHtml });
    found.push({ path: pagePath, title });
  }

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
  const pages = kept.concat(added);
  const nextSrc = replaceCatalog(catalogSrc, pages);
  const catalogChanged = nextSrc !== catalogSrc;
  const retitled = kept.filter((p) => byPath.get(p.path).title !== p.title);

  return { catalogSrc, nextSrc, catalogChanged, htmlWrites, added, removed, retitled };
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
