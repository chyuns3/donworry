// node --test tools/finlife
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { addSnapshot, companyName, mentionsFirstCustomer, onePerPerson, saleLimits, oneLine, parseAge, parseMonthlyLimit, pickOption, shortLine, toProducts, topByRate } from './convert.mjs';

// 공식 가이드의 필드 이름을 따른 작은 예시 응답
const deposit = {
  baseList: [
    {
      fin_co_no: '0010001', kor_co_nm: '가나은행', fin_prdt_cd: 'A1', fin_prdt_nm: '가나 정기예금 ',
      join_way: '인터넷,스마트폰', spcl_cnd: '1. 급여이체 시 0.3%p', join_member: '실명의 개인', etc_note: '',
    },
    {
      fin_co_no: '0010001', kor_co_nm: '가나은행', fin_prdt_cd: 'A2', fin_prdt_nm: '6개월만 있는 예금',
      join_way: '영업점', spcl_cnd: '없음', join_member: '제한없음', etc_note: '',
    },
  ],
  optionList: [
    { fin_co_no: '0010001', fin_prdt_cd: 'A1', intr_rate_type: 'M', save_trm: '12', intr_rate: 3.0, intr_rate2: 3.6 },
    { fin_co_no: '0010001', fin_prdt_cd: 'A1', intr_rate_type: 'S', save_trm: '12', intr_rate: 2.9, intr_rate2: 3.4 },
    { fin_co_no: '0010001', fin_prdt_cd: 'A1', intr_rate_type: 'S', save_trm: '24', intr_rate: 3.1, intr_rate2: 3.5 },
    { fin_co_no: '0010001', fin_prdt_cd: 'A2', intr_rate_type: 'S', save_trm: '6', intr_rate: 2.5, intr_rate2: 2.5 },
  ],
};

test('12개월 단리 옵션을 고르고, 12개월이 없는 상품은 뺀다', () => {
  const products = toProducts(deposit, 'deposit');
  assert.equal(products.length, 1);
  const p = products[0];
  assert.equal(p.id, 'd-0010001-A1');
  assert.equal(p.name, '가나 정기예금');
  assert.equal(p.rate, 3.4); // 단리(S) 12개월의 최고 우대 금리
  assert.equal(p.kind, 'deposit');
  assert.equal(p.risk, 1);
  assert.equal(p.baseRate, 2.9); // 우대 없이 받는 기본 금리
});

test('적금은 정액적립식을 먼저 고른다', () => {
  const o = pickOption([
    { save_trm: '12', intr_rate_type: 'S', rsrv_type: 'F', intr_rate: 4, intr_rate2: 5 },
    { save_trm: '12', intr_rate_type: 'S', rsrv_type: 'S', intr_rate: 3, intr_rate2: 4 },
  ]);
  assert.equal(o.rsrv_type, 'S');
});

test('가입 대상 글에서 나이를 읽는다', () => {
  assert.deepEqual(parseAge('만19세~34세 이하 개인'), { minAge: 19, maxAge: 34 });
  assert.deepEqual(parseAge('만 34세 이하 청년'), { minAge: null, maxAge: 34 });
  assert.deepEqual(parseAge('만 60세 이상'), { minAge: 60, maxAge: null });
  assert.deepEqual(parseAge('실명의 개인'), { minAge: null, maxAge: null });
  // 실제 공시 문구
  assert.deepEqual(parseAge('만 17세 미만의 실명의 개인'), { minAge: null, maxAge: 16 });
  assert.deepEqual(parseAge('만 0세 이상 만 17세 미만의 실명의 내국인'), { minAge: 0, maxAge: 16 });
  assert.deepEqual(parseAge('만 19세 이상 ~ 만 39세 이하 개인'), { minAge: 19, maxAge: 39 });
});

test('회사 이름에서 주식회사를 뺀다', () => {
  assert.equal(companyName('주식회사 카카오뱅크'), '카카오뱅크');
  assert.equal(companyName('농협은행주식회사'), '농협은행');
});

test('이름의 줄바꿈은 한 칸으로', () => {
  assert.equal(oneLine('오면우대! 하면우대!\n정기적금 '), '오면우대! 하면우대! 정기적금');
});

test('한 달 한도를 원 단위로 읽는다', () => {
  assert.equal(parseMonthlyLimit('1인당 월 50만원 이내'), 500000);
  assert.equal(parseMonthlyLimit('월 최대 300,000원'), 300000);
  assert.equal(parseMonthlyLimit('한도 없음'), null);
});

test('긴 문장은 첫 줄만, 60자로 줄인다', () => {
  assert.equal(shortLine('1. 급여이체 시 0.3%p\n2. 카드 실적'), '급여이체 시 0.3%p');
  assert.equal(shortLine('가'.repeat(80)).length, 60);
  assert.equal(shortLine(''), null);
});

test('금리 높은 순으로 n개만 남긴다', () => {
  const list = topByRate([{ rate: 1 }, { rate: 3 }, { rate: 2 }], 2);
  assert.deepEqual(list.map((p) => p.rate), [3, 2]);
});

test('아이 전용 상품은 빼고, 금융사마다 2개까지만', () => {
  const list = topByRate(
    [
      { provider: 'A', rate: 9, maxAge: 16 },
      { provider: 'A', rate: 5 },
      { provider: 'A', rate: 4 },
      { provider: 'A', rate: 3 },
      { provider: 'B', rate: 2, maxAge: 39 },
    ],
    10,
  );
  assert.deepEqual(list.map((p) => `${p.provider}${p.rate}`), ['A5', 'A4', 'B2']);
});

test('적금 한 달 한도는 max_limit을 쓴다', () => {
  const [p] = toProducts(
    {
      baseList: [{ fin_co_no: '1', fin_prdt_cd: 'x', kor_co_nm: '은행', fin_prdt_nm: '적금', max_limit: 300000 }],
      optionList: [{ fin_co_no: '1', fin_prdt_cd: 'x', save_trm: '12', intr_rate_type: 'S', rsrv_type: 'S', intr_rate: 3, intr_rate2: 4 }],
    },
    'savings',
  );
  assert.equal(p.maxMonthly, 300000);
});

test('금리 기록: 바뀐 날만 쌓고, 같은 날은 덮어쓴다', () => {
  let h = addSnapshot({}, [{ id: 'a', rate: 3 }], '2026-12-10');
  h = addSnapshot(h, [{ id: 'a', rate: 3 }], '2026-12-11'); // 같은 금리 → 그대로
  h = addSnapshot(h, [{ id: 'a', rate: 3.2 }], '2026-12-12');
  h = addSnapshot(h, [{ id: 'a', rate: 3.3 }], '2026-12-12'); // 같은 날 다시 받음
  assert.deepEqual(h.a, [
    { date: '2026-12-10', rate: 3 },
    { date: '2026-12-12', rate: 3.3 },
  ]);
});

test('판매 기간·수량 한정과 1인 1계좌를 읽는다 (실제 공시 문구)', () => {
  const note = '* 흥국생명 배구단 핑크스파이더스의 경기 성과에 따라 우대금리를 제공\n* 1인 1계좌 제한\n* 판매기간: 26.10.23 ~ 27.02.16\n* 판매한도: 10,000좌';
  assert.deepEqual(saleLimits(note), ['판매기간: 26.10.23 ~ 27.02.16', '판매한도: 10,000좌']);
  assert.equal(onePerPerson(note), true);
  assert.deepEqual(saleLimits('가입기간: 12개월'), []);
  assert.equal(onePerPerson('실명의 개인'), false);
});

test('첫 거래 고객 조건을 읽는다', () => {
  assert.equal(mentionsFirstCustomer('실명의 개인중 첫거래(주1) 또는 장기미거래(주2) 고객'), true);
  assert.equal(mentionsFirstCustomer('② 최초거래 고객 우대 0.5%p'), true);
  assert.equal(mentionsFirstCustomer('신규고객 우대금리'), true);
  assert.equal(mentionsFirstCustomer('실명의 개인'), false);
});
