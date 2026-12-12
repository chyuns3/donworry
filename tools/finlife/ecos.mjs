// 한국은행 ECOS에서 시중 평균 금리(최근 24개월)를 받아 db.json 예금·적금에 붙인다.
// 상품별 지난 금리는 금감원이 주지 않아서, 차트에 '시중 평균'을 함께 그려 흐름을 보여 준다.
//
//   node tools/finlife/ecos.mjs      ← npm run data에서 fetch.mjs 다음에 실행된다
//
// .env의 ECOS_API_KEY로 받아 tools/finlife/market.json에 저장한다 (커밋).
// 키가 없으면 마지막으로 저장한 market.json을 그대로 붙인다.
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

import { forApp, withMarket } from './stats.mjs';

const ROOT = new URL('../../', import.meta.url);
const MONTHS = 24;

/** 상품에 붙일 평균 금리 묶음 (모두 신규취급액 기준, 월별, 연 %) */
export const SERIES = {
  bankDeposit: { table: '121Y002', item: 'BEABAA2113', label: '은행 정기예금(1~2년) 평균' },
  bankSavings: { table: '121Y002', item: 'BEABAA212', label: '은행 정기적금 평균' },
  savingsBankDeposit: {
    table: '121Y004',
    item: 'BEBBBE01',
    label: '저축은행 정기예금(1년) 평균',
  },
};

/** 상품 → 비교할 평균 금리 이름. 저축은행 적금 평균은 따로 없어 은행 정기적금 평균과 비교한다. */
export function seriesFor(product) {
  if (product.kind === 'deposit') {
    return product.providerGroup === '030300' ? 'savingsBankDeposit' : 'bankDeposit';
  }
  if (product.kind === 'savings') return 'bankSavings';
  return null;
}

/** ECOS 응답 → [{ date: 'YYYY-MM-15', rate }] (월 가운데 날짜로) */
export function toPoints(json) {
  const rows = json?.StatisticSearch?.row ?? [];
  return rows
    .filter((r) => r.DATA_VALUE !== '' && !Number.isNaN(Number(r.DATA_VALUE)))
    .map((r) => ({ date: `${r.TIME.slice(0, 4)}-${r.TIME.slice(4, 6)}-15`, rate: Number(r.DATA_VALUE) }));
}

function ym(d) {
  return `${d.getFullYear()}${String(d.getMonth() + 1).padStart(2, '0')}`;
}

function apiKey() {
  const env = new URL('.env', ROOT);
  if (!existsSync(env)) return null;
  const line = readFileSync(env, 'utf8')
    .replace(/^﻿/, '')
    .split(/\r?\n/)
    .find((l) => l.startsWith('ECOS_API_KEY='));
  return line?.slice('ECOS_API_KEY='.length).trim() || null;
}

async function download(key) {
  const now = new Date();
  const from = new Date(now.getFullYear(), now.getMonth() - MONTHS, 1);
  const market = { source: '한국은행 경제통계시스템(ECOS), 신규취급액 기준', series: {} };
  for (const [name, s] of Object.entries(SERIES)) {
    const url = `https://ecos.bok.or.kr/api/StatisticSearch/${key}/json/kr/1/${MONTHS + 6}/${s.table}/M/${ym(from)}/${ym(now)}/${s.item}`;
    const res = await fetch(url, { signal: AbortSignal.timeout(15000) });
    const json = await res.json();
    if (!json.StatisticSearch) {
      const err = json.RESULT ?? {};
      throw new Error(`ECOS 오류 ${err.CODE ?? res.status}: ${err.MESSAGE ?? ''}`);
    }
    const points = toPoints(json);
    market.series[name] = { label: s.label, points };
    console.log(`  ${s.label}: ${points.length}개월 (${points[0]?.date.slice(0, 7)} ~ ${points.at(-1)?.date.slice(0, 7)})`);
  }
  return market;
}

async function main() {
  const marketUrl = new URL('tools/finlife/market.json', ROOT);
  const key = apiKey();
  let market;
  if (key) {
    market = await download(key);
    writeFileSync(marketUrl, `${JSON.stringify(market, null, 2)}\n`);
  } else if (existsSync(marketUrl)) {
    market = JSON.parse(readFileSync(marketUrl, 'utf8'));
    console.log('.env에 ECOS_API_KEY가 없어서 저장해 둔 시중 평균 금리를 써요.');
  } else {
    console.log('.env에 ECOS_API_KEY가 없어서 시중 평균 금리를 넣지 않았어요.');
    return;
  }

  const dbUrl = new URL('db.json', ROOT);
  const db = JSON.parse(readFileSync(dbUrl, 'utf8'));
  let n = 0;
  for (const p of db.products) {
    const name = seriesFor(p);
    const s = name && market.series[name];
    if (!s) continue;
    p.market = { label: s.label, source: market.source, points: s.points };
    n++;
  }
  // 돈워리 통계에 '시중 평균보다 기본 금리가 높은 상품 비율'을 더한다
  const statsUrl = new URL('tools/finlife/stats.json', ROOT);
  if (existsSync(statsUrl)) {
    db.stats = forApp(withMarket(JSON.parse(readFileSync(statsUrl, 'utf8')), market));
  }
  writeFileSync(dbUrl, `${JSON.stringify(db, null, 2)}\n`);
  console.log(`시중 평균 금리: 예금·적금 ${n}개에 붙임`);
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  main().catch((e) => {
    console.error(e.message);
    process.exit(1);
  });
}
