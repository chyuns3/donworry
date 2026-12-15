import { test } from 'node:test';
import assert from 'node:assert/strict';

import { average, buildChanges, buildStats, forApp, median, rateOn, withMarket } from './stats.mjs';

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

test('그날 금리는 그날까지의 마지막 기록', () => {
  const pts = [{ date: '2026-12-10', rate: 3.5 }, { date: '2026-12-15', rate: 3.4 }];
  assert.equal(rateOn(pts, '2026-12-12'), 3.5);
  assert.equal(rateOn(pts, '2026-12-15'), 3.4);
  assert.equal(rateOn(pts, '2026-12-09'), null);
});

test('처음 기록한 날·지난번과 견준 금리 변화', () => {
  const now = [
    { id: 'a', name: 'A', provider: '가', kind: 'deposit', rate: 3.4 },
    { id: 'b', name: 'B', provider: '나', kind: 'deposit', rate: 3.8 },
    { id: 'c', name: 'C', provider: '다', kind: 'savings', rate: 3.0 },
    { id: 'd', name: 'D', provider: '라', kind: 'savings', rate: 9.0, maxAge: 18 }, // 아이 전용
  ];
  const history = {
    a: [{ date: '2026-12-10', rate: 3.5 }, { date: '2026-12-15', rate: 3.4 }],
    b: [{ date: '2026-12-10', rate: 3.6 }, { date: '2026-12-12', rate: 3.8 }],
    c: [{ date: '2026-12-12', rate: 3.0 }], // 12/12에 처음 나옴
    d: [{ date: '2026-12-10', rate: 8.0 }, { date: '2026-12-15', rate: 9.0 }],
  };
  const c = buildChanges(now, history, '2026-12-15');
  assert.deepEqual(c.dates, ['2026-12-10', '2026-12-12', '2026-12-15']);
  assert.equal(c.sinceFirst.from, '2026-12-10');
  assert.equal(c.sinceFirst.n, 2); // c는 그날 없었고 d는 아이 전용
  assert.equal(c.sinceFirst.up, 1);
  assert.equal(c.sinceFirst.down, 1);
  assert.deepEqual(c.sinceFirst.topUp, [{ name: 'B', provider: '나', kind: 'deposit', before: 3.6, after: 3.8, diff: 0.2 }]);
  assert.equal(c.sinceFirst.topDown[0].name, 'A');
  assert.deepEqual(c.sinceLast, { from: '2026-12-12', n: 3, up: 0, down: 1 });
});

test('가장 많이 오른 상품은 금융사마다 하나씩', () => {
  const now = ['a', 'b', 'c'].map((id, i) => ({ id, name: id, provider: i < 2 ? '가' : '나', kind: 'deposit', rate: 4 }));
  const history = Object.fromEntries(now.map((p) => [p.id, [{ date: '2026-12-10', rate: 3 }]]));
  const c = buildChanges(now, history, '2026-12-15');
  assert.deepEqual(c.sinceFirst.topUp.map((m) => m.provider), ['가', '나']);
});

test('기록이 오늘 하루뿐이면 변화가 없다', () => {
  const c = buildChanges([], { a: [{ date: '2026-12-15', rate: 3 }] }, '2026-12-15');
  assert.equal(c.sinceFirst, null);
});
