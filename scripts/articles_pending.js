#!/usr/bin/env node
/**
 * Lists search articles that are in the catalog and not yet placed.
 *
 * A guide is placed when some glossary term or directory category has it in
 * `guides`, or when scripts/guide_index_only.json names it with a reason.
 * The index page lists every catalog article either way.
 *
 * Prints the pending paths and exits 0. A missing placement is a reading
 * that has not been made yet, so this does not fail the build.
 *
 *   node scripts/articles_pending.js
 */
const fs = require('fs');
const path = require('path');
const { load } = require('./lib/extract_data');

const ROOT = path.join(__dirname, '..');
const CATALOG = path.join(ROOT, 'lib', 'guide-pages.ts');
const SKIP = path.join(__dirname, 'guide_index_only.json');

function parseCatalog(src) {
  const block = src.match(/export const GUIDE_PAGES: GuidePage\[\] = \[([\s\S]*?)\];/);
  if (!block) throw new Error('GUIDE_PAGES array not found in lib/guide-pages.ts');
  const body = block[1];
  const pages = [];
  const re = /\{\s*path:\s*'((?:\\'|[^'])*)',\s*title:\s*'((?:\\'|[^'])*)'\s*\}/g;
  let m;
  while ((m = re.exec(body))) {
    pages.push({
      path: m[1].replace(/\\'/g, "'").replace(/\\\\/g, '\\'),
      title: m[2].replace(/\\'/g, "'").replace(/\\\\/g, '\\'),
    });
  }
  const declared = (body.match(/\{\s*path:\s*'/g) || []).length;
  if (declared !== pages.length) {
    throw new Error(`GUIDE_PAGES has ${declared} path entries and ${pages.length} parsed`);
  }
  return pages;
}

function collectHrefs(node, into) {
  const guides = node && node.guides;
  if (!Array.isArray(guides)) return;
  for (const guide of guides) {
    if (guide && guide.href) into.add(String(guide.href).split('?')[0].replace(/\/$/, '') || '/');
  }
}

function main() {
  const pages = parseCatalog(fs.readFileSync(CATALOG, 'utf8'));
  const data = load();
  const linked = new Set();
  for (const term of Object.values(data.terms || {})) collectHrefs(term, linked);
  for (const cat of Object.values(data.DATA || {})) collectHrefs(cat, linked);

  const skip = JSON.parse(fs.readFileSync(SKIP, 'utf8'));
  if (!Array.isArray(skip)) throw new Error('guide_index_only.json must be an array');
  const skipped = new Set(skip.map((row) => row && row.path).filter(Boolean));

  const pending = pages.filter((page) => !linked.has(page.path) && !skipped.has(page.path));
  if (!pending.length) {
    console.log('Every catalog guide is linked from the glossary or a category, or listed as index-only.');
    return;
  }
  console.log('Guides still to place:');
  for (const page of pending) console.log(`  ${page.path}  ${page.title}`);
}

main();
