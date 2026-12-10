import { test } from 'node:test';
import assert from 'node:assert/strict';

import { seriesFor, toPoints } from './ecos.mjs';

test('ECOS 응답을 월 가운데 날짜의 금리로', () => {
  const json = {
    StatisticSearch: {
      row: [
        { TIME: '202609', DATA_VALUE: '3.58' },
        { TIME: '202610', DATA_VALUE: '3.77' },
        { TIME: '202611', DATA_VALUE: '' },
      ],
    },
  };
  assert.deepEqual(toPoints(json), [
    { date: '2026-09-15', rate: 3.58 },
    { date: '2026-10-15', rate: 3.77 },
  ]);
});

test('은행 예금·저축은행 예금·적금마다 비교할 평균이 다르다', () => {
  assert.equal(seriesFor({ kind: 'deposit', providerGroup: '020000' }), 'bankDeposit');
  assert.equal(seriesFor({ kind: 'deposit', providerGroup: '030300' }), 'savingsBankDeposit');
  assert.equal(seriesFor({ kind: 'savings', providerGroup: '030300' }), 'bankSavings');
  assert.equal(seriesFor({ kind: 'etf' }), null);
});
