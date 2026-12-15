// finlife(금융감독원 금융상품한눈에) 예금·적금을 받아 db.json을 만든다.
//
//   node tools/finlife/fetch.mjs            ← .env의 FINLIFE_API_KEY로 실제 데이터
//   node tools/finlife/fetch.mjs --sample   ← 키 없이 앱의 예시 데이터로 db.json
//
// 앱은 finlife를 직접 부르지 않는다 (키를 앱에 넣지 않기 위해). 이 스크립트가 만든 db.json을
// json-server가 읽고, 앱은 json-server에서 상품을 받는다.
import { readFileSync, writeFileSync, existsSync } from 'node:fs';
import { addSnapshot, toProducts, topByRate } from './convert.mjs';
import { buildChanges, buildStats, forApp } from './stats.mjs';

const ROOT = new URL('../../', import.meta.url);
const read = (path) => JSON.parse(readFileSync(new URL(path, ROOT), 'utf8'));

// 공식 가이드는 http 주소를 안내한다. https를 먼저 쓰고, 연결이 안 되면 http로 다시 시도한다.
const BASES = ['https://finlife.fss.or.kr/finlifeapi', 'http://finlife.fss.or.kr/finlifeapi'];
const GROUPS = [
  ['020000', '은행'],
  ['030300', '저축은행'],
];
// 은행·저축은행마다, 예금·적금마다 금리 높은 순으로 8개씩 (저축은행만 남지 않게).
const KEEP_PER_GROUP = 8;

function apiKey() {
  const envUrl = new URL('.env', ROOT);
  if (!existsSync(envUrl)) return null;
  const line = readFileSync(envUrl, 'utf8')
    .replace(/^\uFEFF/, '') // 메모장 등이 붙이는 BOM
    .split(/\r?\n/)
    .find((l) => l.startsWith('FINLIFE_API_KEY='));
  const key = line?.slice('FINLIFE_API_KEY='.length).trim();
  return key || null;
}

async function fetchAll(endpoint, key, group) {
  const merged = { baseList: [], optionList: [] };
  for (let page = 1; ; page++) {
    const query = `${endpoint}.json?auth=${key}&topFinGrpNo=${group}&pageNo=${page}`;
    let res;
    for (const base of BASES) {
      try {
        res = await fetch(`${base}/${query}`);
        break;
      } catch (e) {
        if (base === BASES.at(-1)) throw new Error(`finlife에 연결하지 못했어요: ${e.message}`);
      }
    }
    if (!res.ok) throw new Error(`${endpoint} ${group} ${page}쪽: HTTP ${res.status}`);
    const { result } = await res.json();
    if (result.err_cd !== '000') {
      throw new Error(`finlife 오류 ${result.err_cd}: ${result.err_msg}`);
    }
    merged.baseList.push(...(result.baseList ?? []));
    merged.optionList.push(...(result.optionList ?? []));
    if (page >= Number(result.max_page_no ?? 1)) return merged;
  }
}

function today() {
  const d = new Date();
  const p = (n) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())}`;
}

async function main() {
  const sample = process.argv.includes('--sample');
  const investments = read('tools/finlife/investments.json');
  // 파킹통장(입출금통장)은 금감원 API가 없어서, 은행연합회 입출금자유예금 비교공시를
  // 옮겨 적은 tools/finlife/parking.json을 쓴다 (손으로 갱신, 파일 안에 기준일)
  const parking = read('tools/finlife/parking.json');
  let savingsProducts;
  let meta;
  // 돈워리 자체 통계 (받은 상품 전부로 계산). 키 없이 만들 때는 마지막으로 계산한 것을 쓴다.
  const statsUrl = new URL('tools/finlife/stats.json', ROOT);
  let stats = existsSync(statsUrl) ? JSON.parse(readFileSync(statsUrl, 'utf8')) : null;

  if (sample) {
    savingsProducts = read('tools/finlife/sample_savings.json');
    meta = { asOf: '2026-12-09', sample: true, source: '예시 데이터' };
  } else {
    const key = apiKey();
    if (!key) {
      console.error('.env에 FINLIFE_API_KEY가 없어요. 키 없이 만들려면 --sample을 붙이세요.');
      process.exit(1);
    }
    const deposits = [];
    const savings = [];
    const all = []; // 12개월 상품 전부 (지금 목록에 없어도 나중에 들어올 때 기록이 있게)
    for (const [group, label] of GROUPS) {
      const d = await fetchAll('depositProductsSearch', key, group);
      const s = await fetchAll('savingProductsSearch', key, group);
      // 권역(은행 020000 / 저축은행 030300): 시중 평균 금리를 고를 때 쓴다
      const dp = toProducts(d, 'deposit').map((p) => ({ ...p, providerGroup: group }));
      const sp = toProducts(s, 'savings').map((p) => ({ ...p, providerGroup: group }));
      console.log(`${label}: 예금 ${dp.length}개, 적금 ${sp.length}개 (12개월 상품만)`);
      all.push(...dp, ...sp);
      deposits.push(...topByRate(dp, KEEP_PER_GROUP));
      savings.push(...topByRate(sp, KEEP_PER_GROUP));
    }
    savingsProducts = [...deposits, ...savings];

    // 금리 기록 (tools/finlife/rate_history.json, 커밋해서 쌓아 간다)
    const historyUrl = new URL('tools/finlife/rate_history.json', ROOT);
    const history = addSnapshot(
      existsSync(historyUrl) ? JSON.parse(readFileSync(historyUrl, 'utf8')) : {},
      all,
      today(),
    );
    writeFileSync(historyUrl, `${JSON.stringify(history)}\n`);
    for (const p of savingsProducts) p.rateHistory = history[p.id] ?? [];
    const days = new Set(Object.values(history).flat().map((h) => h.date));
    console.log(`금리 기록: 상품 ${Object.keys(history).length}개, ${days.size}일치`);
    stats = { ...buildStats(all, savingsProducts, today()), changes: buildChanges(all, history, today()) };
    writeFileSync(statsUrl, `${JSON.stringify(stats, null, 2)}\n`);
    console.log(`통계: 성인 가입 가능 ${stats.n}개 (아이 전용 ${stats.excludedForKids}개 뺌)`);
    meta = {
      asOf: today(),
      sample: false,
      source: '금융감독원 금융상품통합비교공시 (금융상품한눈에)',
    };
  }

  // 앱이 json-server에 쓴 진단 결과(/profiles)와 관심 상품(/favorites)은 그대로 둔다.
  const dbUrl = new URL('db.json', ROOT);
  const old = existsSync(dbUrl) ? JSON.parse(readFileSync(dbUrl, 'utf8')) : {};
  const db = {
    meta,
    products: [...parking, ...savingsProducts, ...investments],
    // ecos.mjs가 시중 평균과 견준 값을 더해 다시 쓴다
    ...(stats ? { stats: forApp(stats) } : {}),
    profiles: old.profiles ?? [],
    favorites: old.favorites ?? [],
  };
  writeFileSync(dbUrl, `${JSON.stringify(db, null, 2)}\n`);
  console.log(
    `db.json: 예금·적금 ${savingsProducts.length}개 + 파킹통장 ${parking.length}개 + 투자 ${investments.length}개 (${meta.source}, ${meta.asOf} 기준)`,
  );
}

main().catch((e) => {
  console.error(e.message);
  process.exit(1);
});
