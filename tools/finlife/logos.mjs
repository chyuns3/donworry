// db.json에 있는 금융회사의 로고를 assets/logos/<금융회사 코드>.png로 한 번만 받아 둔다.
//
//   node tools/finlife/logos.mjs      ← npm run data 뒤에 함께 실행된다 (npm run logos로 따로도)
//
// 앱이 실행 중에 은행 사이트에서 그림을 받지 않게 미리 받아 앱에 넣는다
// (웹에서는 다른 사이트 그림이 막히는 경우가 많고, 은행 사이트가 느리면 화면도 느려진다).
// 홈페이지 주소는 finlife 금융회사 API(companySearch)의 homp_url을 쓴다.
// 로고의 권리는 각 금융회사에 있다. 회사를 알아보기 쉽게 하려고만 쓴다.
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

const ROOT = new URL('../../', import.meta.url);
const OUT = new URL('assets/logos/', ROOT);
const GROUPS = ['020000', '030300'];
const GOOD_SIZE = 48; // 이만하면 카드에서 또렷하다
const MIN_SIZE = 32; // 이보다 작으면(16px 등) 흐릿해서 받지 않고 앱이 글자 아이콘을 쓴다
// finlife homp_url이 인터넷뱅킹 주소라 아이콘이 없는 곳은 대표 홈페이지로
const HOMEPAGE_OVERRIDES = { '0013175': 'https://www.nonghyup.com' };

/** PNG면 [너비, 높이], 아니면 null */
export function pngSize(buf) {
  const sig = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
  if (!buf || buf.length < 24 || sig.some((b, i) => buf[i] !== b)) return null;
  return [buf.readUInt32BE(16), buf.readUInt32BE(20)];
}

/** 홈페이지 HTML에서 아이콘 주소를 큰 것부터 고른다 (apple-touch-icon → png icon). */
export function iconCandidates(html, pageUrl) {
  const found = [];
  for (const tag of String(html).match(/<link\b[^>]*>/gi) ?? []) {
    const rel = tag.match(/\brel\s*=\s*["']?([^"'>]+)/i)?.[1]?.toLowerCase() ?? '';
    const href = tag.match(/\bhref\s*=\s*["']?([^"'\s>]+)/i)?.[1];
    if (!href || !/icon/.test(rel)) continue;
    const size = Number(tag.match(/\bsizes\s*=\s*["']?(\d+)/i)?.[1] ?? 0);
    const apple = rel.includes('apple-touch-icon');
    if (!apple && !/\.png(\?|$)/i.test(href)) continue; // .ico는 앱에서 못 읽는 경우가 있어 뺀다
    try {
      found.push({ url: new URL(href, pageUrl).href, score: (apple ? 1000 : 0) + size });
    } catch {
      // 주소가 깨졌으면 건너뛴다
    }
  }
  return found.sort((a, b) => b.score - a.score).map((f) => f.url);
}

async function get(url) {
  const res = await fetch(url, {
    redirect: 'follow',
    signal: AbortSignal.timeout(8000),
    headers: { 'User-Agent': 'Mozilla/5.0 (donworry data script)' },
  });
  if (!res.ok) throw new Error(`HTTP ${res.status}`);
  return res;
}

async function tryPng(url) {
  try {
    const buf = Buffer.from(await (await get(url)).arrayBuffer());
    const size = pngSize(buf);
    return size ? { buf, size, url } : null;
  } catch {
    return null;
  }
}

async function logoFor(homepage) {
  const origin = new URL(homepage).origin;
  let html = '';
  let pageUrl = homepage;
  try {
    const res = await get(homepage);
    pageUrl = res.url;
    html = await res.text();
  } catch {
    // 홈페이지가 안 열리면 아래 기본 주소만 본다
  }
  const candidates = [
    ...iconCandidates(html, pageUrl),
    `${origin}/apple-touch-icon.png`,
    `${new URL(pageUrl).origin}/apple-touch-icon.png`,
    // 사이트가 큰 아이콘을 따로 두지 않았으면 검색 엔진이 모아 둔 아이콘 (도메인만 보낸다)
    `https://www.google.com/s2/favicons?domain=${new URL(pageUrl).hostname}&sz=128`,
  ];
  let fallback = null;
  for (const url of [...new Set(candidates)]) {
    const png = await tryPng(url);
    if (!png) continue;
    const side = Math.min(...png.size);
    if (side >= GOOD_SIZE) return png;
    if (side >= MIN_SIZE && (!fallback || side > Math.min(...fallback.size))) fallback = png;
  }
  return fallback;
}

function apiKey() {
  const env = new URL('.env', ROOT);
  if (!existsSync(env)) return null;
  const line = readFileSync(env, 'utf8')
    .replace(/^﻿/, '')
    .split(/\r?\n/)
    .find((l) => l.startsWith('FINLIFE_API_KEY='));
  return line?.slice('FINLIFE_API_KEY='.length).trim() || null;
}

async function homepages(key) {
  const map = new Map();
  for (const group of GROUPS) {
    const url = `https://finlife.fss.or.kr/finlifeapi/companySearch.json?auth=${key}&topFinGrpNo=${group}&pageNo=1`;
    const { result } = await (await get(url)).json();
    if (result.err_cd !== '000') throw new Error(`finlife 오류 ${result.err_cd}: ${result.err_msg}`);
    for (const c of result.baseList ?? []) {
      if (c.homp_url) map.set(c.fin_co_no, c.homp_url.trim());
    }
  }
  return map;
}

async function main() {
  const key = apiKey();
  if (!key) {
    console.error('.env에 FINLIFE_API_KEY가 없어서 로고를 받지 않았어요 (앱은 글자 아이콘을 보여 줘요).');
    return;
  }
  const db = JSON.parse(readFileSync(new URL('db.json', ROOT), 'utf8'));
  const codes = [...new Set(db.products.map((p) => p.providerCode).filter(Boolean))];
  mkdirSync(OUT, { recursive: true });
  const todo = codes.filter((c) => !existsSync(new URL(`${c}.png`, OUT)));
  if (todo.length === 0) {
    console.log(`로고: ${codes.length}곳 모두 이미 있어요`);
    return;
  }
  const sites = await homepages(key);
  let saved = 0;
  for (const code of todo) {
    const site = HOMEPAGE_OVERRIDES[code] ?? sites.get(code);
    const name = db.products.find((p) => p.providerCode === code)?.provider;
    if (!site) {
      console.log(`  ${name}: 홈페이지 주소가 없어 건너뜀`);
      continue;
    }
    const logo = await logoFor(site);
    if (!logo) {
      console.log(`  ${name}: 로고를 찾지 못함 (${site})`);
      continue;
    }
    writeFileSync(new URL(`${code}.png`, OUT), logo.buf);
    saved++;
    console.log(`  ${name}: ${logo.size.join('×')} ← ${logo.url}`);
  }
  console.log(`로고: ${saved}곳 새로 받음, ${codes.length - todo.length}곳은 이미 있음`);
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  main().catch((e) => {
    console.error(e.message);
    process.exit(1);
  });
}
