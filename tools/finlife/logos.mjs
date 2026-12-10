// db.json에 있는 금융회사의 정사각형(원형) 심볼 로고를 assets/logos/<금융회사 코드>.png로 받아 두고,
// 회사 대표 색을 db.json의 providerColor에 넣는다.
//
//   node tools/finlife/logos.mjs            ← npm run data 뒤에 함께 실행된다 (npm run logos로 따로도)
//   node tools/finlife/logos.mjs --refresh  ← 이미 받은 로고도 다시 받기
//
// 로고 찾는 순서
//   0. 직접 넣은 로고 (tools/finlife/logo_overrides/<금융회사 코드>.png) — 다시 받아도 덮어쓰지 않음
//   1. 원형 심볼 (뱅크샐러드가 금융회사마다 같은 모양으로 둔 그림, SYMBOLS에 이름을 적어 둔 곳)
//   2. 금융회사 홈페이지의 아이콘 (apple-touch-icon → png 아이콘 → 검색 엔진 아이콘)
//   3. 없거나 32px보다 작으면 받지 않는다 → 앱이 회사 대표 색 바탕에 이름 첫 글자를 보여 준다
// 대표 색은 로고에서 가장 많은 색, 로고가 없으면 홈페이지의 theme-color.
//
// 앱이 실행 중에 은행 사이트에서 그림을 받지 않게 미리 받아 앱에 넣는다
// (웹에서는 다른 사이트 그림이 막히는 경우가 많고, 은행 사이트가 느리면 화면도 느려진다).
// 로고의 권리는 각 금융회사에 있다. 회사를 알아보기 쉽게 하려고만 쓴다.
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

import { brandColor, decodePng, pngSize, themeColor } from './png.mjs';

export { pngSize };

const ROOT = new URL('../../', import.meta.url);
const OUT = new URL('assets/logos/', ROOT);
const GROUPS = ['020000', '030300'];
const GOOD_SIZE = 48; // 이만하면 카드에서 또렷하다
const MIN_SIZE = 32; // 이보다 작으면(16px 등) 흐릿해서 받지 않는다

const SYMBOL_BASE = 'https://cdn.banksalad.com/graphic/color/logo/circle';
/** 금융회사 코드 → 원형 심볼 이름. 계열사 심볼을 함께 쓰는 곳은 계열사 이름. */
export const SYMBOLS = {
  '0010017': 'bnk', // 부산은행 (BNK금융)
  '0010024': 'bnk-kyongnam', // 경남은행 (BNK금융)
  '0010022': 'knj', // 전북은행 (JB금융)
  '0010002': 'sc', // SC제일은행
  '0014807': 'suhyup', // 수협은행
  '0013175': 'nh', // 농협은행
  '0015130': 'kakaobank', // 카카오뱅크
  '0010527': 'dongyang', // 동양저축은행
  '0010345': 'acuon', // 애큐온저축은행
  '0010489': 'cheongju', // 청주저축은행
  '0010560': 'charm', // 참저축은행
  '0013351': 'ok', // OK저축은행
  '0011551': 'heungkuk', // 예가람저축은행 (흥국 계열)
  '0013350': 'welcome', // 웰컴저축은행
  '0010370': 'kyobo-sbi', // 교보SBI저축은행 → SBI저축은행 심볼
  '0010349': 'db', // DB저축은행
  '0010019': 'knj', // 광주은행 (JB금융)
  '0010030': 'kdb', // 한국산업은행
  '0014674': 'kbank', // 케이뱅크
  '0017801': 'toss', // 토스뱅크
};
// finlife homp_url이 인터넷뱅킹 주소라 아이콘이 없는 곳은 대표 홈페이지로
const HOMEPAGE_OVERRIDES = { '0013175': 'https://www.nonghyup.com' };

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

async function homepageInfo(homepage) {
  try {
    const res = await get(homepage);
    return { pageUrl: res.url, html: await res.text() };
  } catch {
    return { pageUrl: homepage, html: '' };
  }
}

async function iconFromHomepage({ pageUrl, html }) {
  const host = new URL(pageUrl).hostname;
  const candidates = [
    ...iconCandidates(html, pageUrl),
    `${new URL(pageUrl).origin}/apple-touch-icon.png`,
    // 사이트가 큰 아이콘을 따로 두지 않았으면 검색 엔진이 모아 둔 아이콘 (도메인만 보낸다)
    `https://www.google.com/s2/favicons?domain=${host}&sz=128`,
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
  if (!key) return map;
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
  const refresh = process.argv.includes('--refresh');
  const dbUrl = new URL('db.json', ROOT);
  const db = JSON.parse(readFileSync(dbUrl, 'utf8'));
  const names = new Map(
    db.products.filter((p) => p.providerCode).map((p) => [p.providerCode, p.provider]),
  );
  mkdirSync(OUT, { recursive: true });
  const colorsUrl = new URL('tools/finlife/brand_colors.json', ROOT);
  const colors = existsSync(colorsUrl) ? JSON.parse(readFileSync(colorsUrl, 'utf8')) : {};
  const sites = await homepages(apiKey());
  let saved = 0;

  for (const [code, name] of names) {
    const file = new URL(`${code}.png`, OUT);
    if (!refresh && existsSync(file) && colors[code]) continue;

    let logo = null;
    let page = null;
    const own = new URL(`tools/finlife/logo_overrides/${code}.png`, ROOT);
    if (existsSync(own)) {
      const buf = readFileSync(own);
      if (pngSize(buf)) logo = { buf, size: pngSize(buf), url: 'logo_overrides' };
    }
    if (!logo && SYMBOLS[code]) logo = await tryPng(`${SYMBOL_BASE}/${SYMBOLS[code]}.png`);
    const site = HOMEPAGE_OVERRIDES[code] ?? sites.get(code);
    if (!logo && site) {
      page = await homepageInfo(site);
      logo = await iconFromHomepage(page);
    }

    if (logo) {
      writeFileSync(file, logo.buf);
      saved++;
      console.log(`  ${name}: ${logo.size.join('×')} ← ${logo.url}`);
    } else {
      console.log(`  ${name}: 로고를 찾지 못함 → 글자 아이콘`);
    }
    const color =
      brandColor(decodePng(logo?.buf ?? (existsSync(file) ? readFileSync(file) : null))) ??
      themeColor(page?.html ?? (site ? (await homepageInfo(site)).html : ''));
    if (color) colors[code] = color;
  }

  writeFileSync(colorsUrl, `${JSON.stringify(colors, null, 2)}\n`);
  for (const p of db.products) {
    if (p.providerCode && colors[p.providerCode]) p.providerColor = colors[p.providerCode];
  }
  writeFileSync(dbUrl, `${JSON.stringify(db, null, 2)}\n`);
  console.log(`로고: ${saved}곳 받음, 대표 색 ${Object.keys(colors).length}곳`);
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  main().catch((e) => {
    console.error(e.message);
    process.exit(1);
  });
}
