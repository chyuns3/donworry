// 돈워리 자체 통계: finlife에서 받은 12개월 예금·적금 '전부'를 세어 본다.
// db.json에는 금리 높은 상품 몇 개만 남기므로, 전체를 볼 수 있는 때는 fetch.mjs가 받은 직후뿐이다.
// 그래서 fetch.mjs가 여기서 통계를 만들어 tools/finlife/stats.json(커밋)과 db.json의 stats에 넣고,
// ecos.mjs가 한국은행 시중 평균과 견준 값을 더한다.
// 상품 하나하나가 아니라 숫자 묶음(개수·평균·가운데값)만 남긴다.
import { seriesFor } from './ecos.mjs';

export const GROUP_LABELS = {
  'deposit-020000': '은행 예금',
  'deposit-030300': '저축은행 예금',
  'savings-020000': '은행 적금',
  'savings-030300': '저축은행 적금',
};

const round = (n) => Math.round(n * 100) / 100;

export function average(nums) {
  return nums.length ? round(nums.reduce((a, b) => a + b, 0) / nums.length) : null;
}

export function median(nums) {
  if (!nums.length) return null;
  const s = [...nums].sort((a, b) => a - b);
  const mid = Math.floor(s.length / 2);
  return round(s.length % 2 ? s[mid] : (s[mid - 1] + s[mid]) / 2);
}

const baseOf = (p) => p.baseRate ?? p.rate;
const bonusOf = (p) => round(p.rate - baseOf(p));

/** 사회 초년생·노인이 가입할 수 없는 상품(아이 전용)은 topByRate처럼 뺀다. */
export const forAdults = (p) => !(p.maxAge != null && p.maxAge < 19);

function summarize(list) {
  const bonuses = list.map(bonusOf);
  return {
    n: list.length,
    baseAvg: average(list.map(baseOf)),
    baseMedian: median(list.map(baseOf)),
    maxAvg: average(list.map((p) => p.rate)),
    maxMedian: median(list.map((p) => p.rate)),
    bonusAvg: average(bonuses),
    // 우대 조건을 채워야 1%p 넘게 더 받는 상품의 비율 (0~1)
    bigBonusShare: list.length ? round(bonuses.filter((b) => b >= 1).length / list.length) : null,
  };
}

/**
 * all: 받은 12개월 예금·적금 전부 (toProducts 결과에 providerGroup을 붙인 것)
 * picked: 그중 앱 목록에 남긴 상품
 */
export function buildStats(all, picked, asOf) {
  const adults = all.filter(forAdults);
  const groups = Object.entries(GROUP_LABELS).map(([key, label]) => {
    const [kind, group] = key.split('-');
    const list = adults.filter((p) => p.kind === kind && p.providerGroup === group);
    return {
      key,
      kind,
      group,
      label,
      ...summarize(list),
      // 시중 평균과 견줄 때 쓴다 (ecos.mjs). 앱에는 보내지 않는다.
      baseRates: list.map(baseOf).sort((a, b) => a - b),
    };
  });
  return {
    asOf,
    source: '금융감독원 금융상품한눈에 12개월 예금·적금을 돈워리가 직접 계산',
    n: adults.length,
    excludedForKids: all.length - adults.length,
    groups,
    all: summarize(adults),
    picked: summarize(picked),
    conditions: {
      firstCustomerOnly: adults.filter((p) => p.firstCustomerOnly).length,
      ageLimited: adults.filter((p) => p.minAge != null || p.maxAge != null).length,
    },
    versusMarket: [],
  };
}

/**
 * 권역마다 한국은행 시중 평균(가장 최근 달)보다 기본 금리가 높거나 같은 상품의 비율.
 * 저축은행 적금 평균은 ECOS에 없어 은행 정기적금 평균과 견준다 (seriesFor와 같은 규칙).
 */
export function withMarket(stats, market) {
  const versusMarket = [];
  for (const g of stats.groups) {
    const name = seriesFor({ kind: g.kind, providerGroup: g.group });
    const last = market?.series?.[name]?.points?.at(-1);
    if (!last || !g.baseRates?.length) continue;
    const above = g.baseRates.filter((r) => r >= last.rate).length;
    versusMarket.push({
      key: g.key,
      label: g.label,
      marketLabel: market.series[name].label,
      marketRate: last.rate,
      marketMonth: last.date.slice(0, 7),
      n: g.baseRates.length,
      aboveShare: round(above / g.baseRates.length),
    });
  }
  return { ...stats, versusMarket, marketSource: market?.source ?? '' };
}

/** 기록에서 그날 금리 (기록은 바뀐 날만 남기므로, 그날까지의 마지막 값) */
export function rateOn(points, date) {
  let rate = null;
  for (const p of points ?? []) if (p.date <= date) rate = p.rate;
  return rate;
}

function countMoves(adults, history, from) {
  const moves = [];
  for (const p of adults) {
    const before = rateOn(history[p.id], from);
    if (before == null) continue; // 그날에는 없던 상품
    moves.push({ name: p.name, provider: p.provider, kind: p.kind, before, after: p.rate, diff: round(p.rate - before) });
  }
  return {
    from,
    n: moves.length,
    up: moves.filter((m) => m.diff > 0).length,
    down: moves.filter((m) => m.diff < 0).length,
    moves,
  };
}

/**
 * 돈워리가 받을 때마다 쌓은 금리 기록(rate_history.json)으로 본 최고 금리 변화.
 * finlife는 지난 금리를 주지 않아서, 처음 받은 날부터만 셀 수 있다.
 * - 처음 기록한 날 → 오늘: 오른·내린 상품 수와 가장 많이 오른·내린 상품 3개씩
 * - 지난번 받은 날 → 오늘: 오른·내린 상품 수
 */
export function buildChanges(all, history, today) {
  const dates = [...new Set(Object.values(history).flat().map((h) => h.date))].sort();
  const past = dates.filter((d) => d < today);
  if (!past.length) return { dates, sinceFirst: null, sinceLast: null };
  const adults = all.filter(forAdults);
  const first = countMoves(adults, history, past[0]);
  const last = countMoves(adults, history, past.at(-1));
  // 한 금융사가 셋을 다 채우지 않게 금융사마다 하나씩
  const pick = (list) => {
    const seen = new Set();
    return list.filter((m) => !seen.has(m.provider) && seen.add(m.provider)).slice(0, 3);
  };
  const byDiff = [...first.moves].sort((a, b) => b.diff - a.diff);
  return {
    dates,
    sinceFirst: {
      from: first.from,
      n: first.n,
      up: first.up,
      down: first.down,
      topUp: pick(byDiff.filter((m) => m.diff > 0)),
      topDown: pick(byDiff.filter((m) => m.diff < 0).reverse()),
    },
    sinceLast: { from: last.from, n: last.n, up: last.up, down: last.down },
  };
}

/** db.json에 넣을 모양: 상품별 숫자 목록(baseRates)은 뺀다. */
export function forApp(stats) {
  return { ...stats, groups: stats.groups.map(({ baseRates, ...g }) => g) };
}
