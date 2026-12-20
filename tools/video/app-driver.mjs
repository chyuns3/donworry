// Flutter 웹 앱을 접근성 트리(flt-semantics)로 찾아 누르는 도우미.
// 영상에 손가락이 보이도록 누르는 곳에 동그라미를 띄운다.
const WJ = /\u2060/g;

export async function enableSemantics(page) {
  await page.locator('flt-semantics-placeholder').dispatchEvent('click').catch(() => {});
  await page.waitForTimeout(600);
  await page.addStyleTag({
    content: `.dw-touch{position:fixed;width:44px;height:44px;margin:-22px 0 0 -22px;border-radius:50%;
      background:rgba(75,63,209,.28);border:2px solid rgba(75,63,209,.7);pointer-events:none;z-index:99999;
      transition:transform .35s ease-out,opacity .35s ease-out}`,
  });
}

/** 화면에 보이는 접근성 이름들 */
export async function names(page) {
  return page.locator('flt-semantics').evaluateAll((els) =>
    els
      .map((e) => ({
        role: e.getAttribute('role') ?? '',
        text: ((e.getAttribute('aria-label') ?? '') || e.textContent || '').replace(/\u2060/g, '').trim(),
        y: Math.round(e.getBoundingClientRect().y),
      }))
      .filter((n) => n.text));
}

/** 이름(일부)으로 찾은 요소의 가운데 좌표. role을 주면 그 역할만 */
export async function find(page, text, { role, nth = 0 } = {}) {
  const boxes = await page.locator('flt-semantics').evaluateAll(
    (els, [text, role]) =>
      els
        .filter((e) => !role || e.getAttribute('role') === role)
        .filter((e) => (((e.getAttribute('aria-label') ?? '') || e.textContent || '').replace(/\u2060/g, '')).includes(text))
        .map((e) => e.getBoundingClientRect())
        .filter((r) => r.width > 0 && r.height > 0 && r.y < innerHeight && r.bottom > 0)
        .sort((a, b) => a.width * a.height - b.width * b.height)
        .map((r) => ({ x: r.x + r.width / 2, y: r.y + r.height / 2 })),
    [text.replace(WJ, ''), role],
  );
  if (!boxes[nth]) throw new Error(`화면에서 "${text}"을(를) 찾지 못함`);
  return boxes[nth];
}

export async function touchAt(page, { x, y }) {
  await page.evaluate(({ x, y }) => {
    const d = document.createElement('div');
    d.className = 'dw-touch';
    d.style.left = `${x}px`;
    d.style.top = `${y}px`;
    document.body.appendChild(d);
    requestAnimationFrame(() => requestAnimationFrame(() => { d.style.transform = 'scale(1.5)'; d.style.opacity = '0'; }));
    setTimeout(() => d.remove(), 500);
  }, { x, y });
  await page.mouse.click(x, y);
}

export async function tap(page, text, opts) {
  await touchAt(page, await find(page, text, opts));
}

/** 부드럽게 스크롤 (휠 여러 번) */
export async function scroll(page, dy, { x = 210, y = 450, steps = 12, ms = 25 } = {}) {
  await page.mouse.move(x, y);
  for (let i = 0; i < steps; i++) {
    await page.mouse.wheel(0, dy / steps);
    await page.waitForTimeout(ms);
  }
}

/** 글자 입력 칸을 눌러 천천히 입력 */
export async function typeInto(page, point, text, { delay = 120 } = {}) {
  await touchAt(page, point);
  await page.waitForTimeout(300);
  await page.keyboard.type(text, { delay });
}

/** 요소 둘레에 잠깐 테두리를 그려 눈길을 끈다 */
export async function highlight(page, text, ms = 2600) {
  const boxes = await page.locator('flt-semantics').evaluateAll((els, text) =>
    els.filter((e) => (((e.getAttribute('aria-label') ?? '') || e.textContent || '').replace(/\u2060/g, '')).includes(text))
      .map((e) => e.getBoundingClientRect()).filter((r) => r.width > 0)
      .sort((a, b) => a.width * a.height - b.width * b.height)
      .map((r) => ({ x: r.x, y: r.y, w: r.width, h: r.height })), text);
  const b = boxes[0];
  if (!b) throw new Error(`화면에서 "${text}"을(를) 찾지 못함`);
  await page.evaluate(({ b, ms }) => {
    const d = document.createElement('div');
    Object.assign(d.style, { position: 'fixed', left: `${b.x - 8}px`, top: `${b.y - 6}px`, width: `${b.w + 16}px`, height: `${b.h + 12}px`,
      border: '3px solid #C8322F', borderRadius: '12px', pointerEvents: 'none', zIndex: 99999, boxShadow: '0 0 0 4px rgba(200,50,47,.18)' });
    document.body.appendChild(d);
    setTimeout(() => d.remove(), ms);
  }, { b, ms });
}

/** 대본의 동작 하나 */
export async function run(page, a, { fast = false } = {}) {
  const pause = a.fast || fast ? 320 : 700;
  if (a.tap) { await tap(page, a.tap, { role: a.role, nth: a.nth }); await page.waitForTimeout(pause); }
  if (a.type) { await typeInto(page, { x: a.at[0], y: a.at[1] }, a.type, { delay: a.delay ?? 160 }); await page.waitForTimeout(pause); }
  if (a.scroll) { await scroll(page, a.scroll); await page.waitForTimeout(300); }
  if (a.highlight) await highlight(page, a.highlight);
  if (a.wait) await page.waitForTimeout(a.wait);
}
