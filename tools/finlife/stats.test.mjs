import { test } from 'node:test';
import assert from 'node:assert/strict';

import { average, buildStats, forApp, median, withMarket } from './stats.mjs';

const p = (kind, group, rate, baseRate, extra = {}) => ({
  kind,
  providerGroup: group,
  rate,
  baseRate,
  ...extra,
});

const all = [
  p('deposit', '020000', 3.0, 2.5),
  p('deposit', '020000', 3.6, 2.0),
  p('deposit', '020000', 2.8, 2.8, { minAge: 65 }),
  p('deposit', '030300', 3.5, 3.5, { firstCustomerOnly: true }),
  p('savings', '020000', 7.0, 2.0),
  p('savings', '020000', 9.0, 3.0, { maxAge: 18 }), // 아이 전용 → 뺀다
];

test('평균과 가운데값', () => {
  assert.equal(average([1, 2, 4]), 2.33);
  assert.equal(median([3, 1, 2]), 2);
  assert.equal(median([4, 1, 2, 3]), 2.5);
  assert.equal(average([]), null);
  assert.equal(median([]), null);
});

test('권역·종류마다 기본·최대 금리와 우대 폭을 센다 (아이 전용은 뺀다)', () => {
  const s = buildStats(all, [all[1]], '2026-12-12');
  assert.equal(s.n, 5);
  assert.equal(s.excludedForKids, 1);
  const bankDeposit = s.groups.find((g) => g.key === 'deposit-020000');
  assert.equal(bankDeposit.n, 3);
  assert.equal(bankDeposit.baseMedian, 2.5);
  assert.equal(bankDeposit.maxAvg, 3.13);
  assert.equal(bankDeposit.bonusAvg, 0.7); // (0.5 + 1.6 + 0) / 3
  assert.equal(bankDeposit.bigBonusShare, 0.33);
  assert.equal(s.groups.find((g) => g.key === 'savings-020000').n, 1);
  assert.equal(s.groups.find((g) => g.key === 'savings-030300').n, 0);
  assert.equal(s.picked.n, 1);
  assert.deepEqual(s.conditions, { firstCustomerOnly: 1, ageLimited: 1 });
});

test('시중 평균(가장 최근 달)보다 기본 금리가 높거나 같은 비율', () => {
  const market = {
    source: 'ECOS',
    series: {
      bankDeposit: { label: '은행 정기예금 평균', points: [
        { date: '2026-10-15', rate: 3.0 },
        { date: '2026-11-15', rate: 2.5 },
      ] },
    },
  };
  const s = withMarket(buildStats(all, [], '2026-12-12'), market);
  assert.deepEqual(s.versusMarket, [{
    key: 'deposit-020000',
    label: '은행 예금',
    marketLabel: '은행 정기예금 평균',
    marketRate: 2.5,
    marketMonth: '2026-11',
    n: 3,
    aboveShare: 0.67,
  }]);
});

test('앱에 보낼 때는 상품별 숫자 목록을 뺀다', () => {
  const s = forApp(buildStats(all, [], '2026-12-12'));
  assert.ok(s.groups.every((g) => !('baseRates' in g)));
});
