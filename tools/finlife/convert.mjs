// finlife(금융상품한눈에) 응답을 앱의 Product 형태(db.json products)로 바꾼다.
// 네트워크를 쓰지 않는 순수 함수만 둔다 (tools/finlife/convert.test.mjs로 확인).

/** 12개월 옵션 중 기준이 될 옵션 하나를 고른다 (단리 우선, 최고 우대 금리가 높은 것). */
export function pickOption(options, months = 12) {
  const candidates = options.filter((o) => Number(o.save_trm) === months);
  if (candidates.length === 0) return null;
  const rate = (o) => Number(o.intr_rate2 ?? o.intr_rate ?? 0);
  return [...candidates].sort((a, b) => {
    // 앱 계산기가 단리라서 단리(S)를 먼저 쓴다.
    if (a.intr_rate_type !== b.intr_rate_type) return a.intr_rate_type === 'S' ? -1 : 1;
    // 적금은 자유적립식(F)이 '매달 같은 금액' 계산과 어긋나지 않게 정액적립식(S)을 먼저.
    if ((a.rsrv_type ?? '') !== (b.rsrv_type ?? '')) return a.rsrv_type === 'S' ? -1 : 1;
    return rate(b) - rate(a);
  })[0];
}

/** "만 34세 이하", "만19세~34세", "만 17세 미만" 같은 글에서 나이 조건을 읽는다. 못 읽으면 null. */
export function parseAge(text = '') {
  const t = String(text).replace(/\s+/g, '');
  let minAge = null;
  let maxAge = null;
  const range = t.match(/만?(\d{1,3})세?[~∼-]만?(\d{1,3})세(미만)?/);
  if (range) {
    minAge = Number(range[1]);
    maxAge = Number(range[2]) - (range[3] ? 1 : 0);
  } else {
    const max = t.match(/만?(\d{1,3})세(이하|까지|미만)/);
    const min = t.match(/만?(\d{1,3})세(이상|초과)/);
    if (max) maxAge = Number(max[1]) - (max[2] === '미만' ? 1 : 0);
    if (min) minAge = Number(min[1]) + (min[2] === '초과' ? 1 : 0);
  }
  return { minAge, maxAge };
}

/** "1인당 월 50만원", "월 300,000원" → 원 단위 숫자. 못 읽으면 null. */
export function parseMonthlyLimit(text = '') {
  const t = String(text).replace(/\s+/g, '').replace(/,/g, '');
  const man = t.match(/월(?:최대)?(\d+)만원/);
  if (man) return Number(man[1]) * 10000;
  const won = t.match(/월(?:최대)?(\d{4,})원/);
  if (won) return Number(won[1]);
  return null;
}

/** 공시 이름에 섞인 줄바꿈·겹친 공백을 한 칸으로. */
export function oneLine(text) {
  return String(text ?? '').replace(/\s+/g, ' ').trim();
}

/** '주식회사 카카오뱅크', '농협은행주식회사' → '카카오뱅크', '농협은행' */
export function companyName(text) {
  return oneLine(String(text ?? '').replace(/주식회사|\(주\)|㈜/g, ' '));
}

/**
 * 기타 유의사항에서 판매 기간·수량 한정 문구를 뽑는다 (금리가 높은 이유로 보여 준다).
 * 예) '판매기간: 26.10.23 ~ 27.02.16', '판매한도: 10,000좌'
 */
export function saleLimits(text = '') {
  return String(text)
    .split(/\r?\n/)
    .map((s) => s.replace(/^[\s\-*·※○●▶0-9.)]+/, '').trim())
    .filter((s) => /판매\s*기간|판매\s*한도|선착순|한정\s*판매|조기\s*(종료|마감)|소진/.test(s))
    .map((s) => (s.length > 40 ? `${s.slice(0, 39)}…` : s))
    .slice(0, 2);
}

const FIRST = /첫\s*거래|첫\s*가입|최초\s*(가입|거래|신규)|신규\s*고객|처음\s*(거래|가입)|장기\s*미거래|생애\s*첫/;

/** 이 은행과 처음 거래하는(또는 오래 거래가 없던) 사람에 관한 조건인가 */
export function mentionsFirstCustomer(text = '') {
  return FIRST.test(String(text));
}

/** 1인 1계좌 상품인가 */
export function onePerPerson(text = '') {
  return /1\s*인\s*1\s*계좌/.test(String(text));
}

/** 긴 공시 문장을 화면 한 줄 크기로 줄인다. */
export function shortLine(text, max = 60) {
  const line = String(text ?? '')
    .replace(/\r/g, '')
    .split('\n')
    .map((s) => s.replace(/^[\s\-*·※○●▶0-9.)]+/, '').trim())
    .find((s) => s.length > 0);
  if (!line) return null;
  return line.length > max ? `${line.slice(0, max - 1)}…` : line;
}

/**
 * finlife 응답(result.baseList + result.optionList)을 Product 목록으로 바꾼다.
 * kind: 'deposit' | 'savings'
 */
export function toProducts(result, kind) {
  const base = result?.baseList ?? [];
  const options = result?.optionList ?? [];
  const products = [];
  for (const b of base) {
    const own = options.filter(
      (o) => o.fin_co_no === b.fin_co_no && o.fin_prdt_cd === b.fin_prdt_cd,
    );
    const option = pickOption(own);
    if (!option) continue; // 12개월 상품이 없으면 계산기와 맞지 않아 뺀다
    const bestRate = Number(option.intr_rate2 ?? option.intr_rate ?? 0);
    const baseRate = Number(option.intr_rate ?? bestRate);
    const age = parseAge(`${b.join_member ?? ''} ${b.etc_note ?? ''}`);
    const conditions = [
      b.join_member ? `가입 대상: ${shortLine(b.join_member)}` : null,
      b.spcl_cnd && !/없음|해당없음/.test(b.spcl_cnd) ? `우대 조건: ${shortLine(b.spcl_cnd)}` : null,
      b.join_way ? `가입 방법: ${b.join_way}` : null,
    ].filter(Boolean);

    products.push({
      id: `${kind === 'deposit' ? 'd' : 's'}-${b.fin_co_no}-${b.fin_prdt_cd}`,
      name: oneLine(b.fin_prdt_nm),
      provider: companyName(b.kor_co_nm),
      // 금융회사 코드. 로고 파일 이름(assets/logos/<코드>.png)으로 쓴다.
      providerCode: b.fin_co_no,
      kind,
      risk: 1,
      rate: bestRate,
      // 우대 조건 없이 받는 기본 금리 (rate - baseRate = 우대금리)
      baseRate,
      summary:
        kind === 'deposit'
          ? '12개월 동안 맡기면 만기에 이자를 받아요'
          : '12개월 동안 매달 같은 금액을 넣어요',
      months: 12,
      minAge: age.minAge,
      maxAge: age.maxAge,
      // 비과세종합저축은 대부분의 예금·적금에 적용할 수 있다 (만 65세 이상, 조건은 바뀔 수 있음)
      taxFreeEligible: true,
      saleLimits: saleLimits(b.etc_note),
      // 가입 대상이 첫 거래 고객뿐인가 / 첫 거래면 우대금리를 주는가
      firstCustomerOnly: mentionsFirstCustomer(b.join_member),
      firstCustomerBonus: mentionsFirstCustomer(b.spcl_cnd),
      onePerPerson: onePerPerson(`${b.etc_note ?? ''} ${b.join_member ?? ''}`),
      // 적금의 max_limit은 한 달 최대 금액이다 (예금은 총액이라 쓰지 않는다).
      maxMonthly:
        kind === 'savings'
          ? Number(b.max_limit) ||
            parseMonthlyLimit(`${b.etc_note ?? ''} ${b.join_member ?? ''}`)
          : null,
      conditions,
    });
  }
  return products;
}

/**
 * 금리 높은 순으로 최대 n개만 남긴다 (목록이 너무 길지 않게).
 * - 성인이 가입할 수 없는 상품(아이 전용 등)은 앱 사용자(사회 초년생·노인)와 맞지 않아 뺀다.
 * - 한 금융사가 목록을 채우지 않게 금융사마다 perProvider개까지만.
 */
export function topByRate(products, n, perProvider = 2) {
  const count = new Map();
  const kept = [];
  for (const p of [...products].sort((a, b) => b.rate - a.rate)) {
    if (p.maxAge != null && p.maxAge < 19) continue;
    const c = count.get(p.provider) ?? 0;
    if (c >= perProvider) continue;
    count.set(p.provider, c + 1);
    kept.push(p);
    if (kept.length === n) break;
  }
  return kept;
}

/**
 * 금리 기록에 오늘 금리를 더한다. finlife는 지난 금리를 주지 않아서 받을 때마다 쌓는다.
 * history: { [상품 id]: [{ date, rate }] }. 마지막 기록과 금리가 같으면 더하지 않는다
 * (같은 날 다시 받으면 그날 값을 바꾼다).
 */
export function addSnapshot(history, products, date) {
  const next = { ...history };
  for (const p of products) {
    const points = [...(next[p.id] ?? [])];
    const last = points.at(-1);
    if (last?.date === date) points.pop();
    if (points.at(-1)?.rate !== p.rate) points.push({ date, rate: p.rate });
    next[p.id] = points;
  }
  return next;
}
