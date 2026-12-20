// 스토어 페이지 화면 3장(docs/store_page/shot1~3)과 store_page.png를 지금 앱으로 다시 찍는다.
//   node store-shots.mjs   (먼저 flutter build web --release, 3000번은 비워 두기)
import { execFileSync, spawn } from 'node:child_process';
import { copyFileSync } from 'node:fs';
import { createConnection } from 'node:net';
import { join } from 'node:path';
import { chromium } from 'playwright-core';
import { enableSemantics, run } from './app-driver.mjs';
import { HERE, ROOT, serveStatic } from './lib.mjs';

const STORE = join(ROOT, 'docs', 'store_page');
const busy = (port) => new Promise((res) => {
  const s = createConnection({ port, host: '127.0.0.1' }, () => { s.end(); res(true); });
  s.on('error', () => res(false));
});
if (await busy(3000)) throw new Error('3000번 json-server를 먼저 꺼 주세요');
copyFileSync(join(ROOT, 'db.json'), join(HERE, 'out', 'db-store.json'));
const json = spawn(`npx json-server --port 3000 "${join(HERE, 'out', 'db-store.json')}"`, { shell: true, stdio: 'ignore' });
const app = await serveStatic(join(ROOT, 'build', 'web'), 8092);
const store = await serveStatic(STORE, 8093);
for (let i = 0; i < 60 && !(await busy(3000)); i++) await new Promise((r) => setTimeout(r, 250));

const browser = await chromium.launch({ channel: 'chrome' });
try {
  const page = await browser.newPage({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, reducedMotion: 'reduce' });
  await page.goto('http://127.0.0.1:8092/');
  await page.waitForTimeout(4000);
  await enableSemantics(page);
  // 사회 초년생: 목돈 모으기, 비상금 석 달 치 있음 → 2단계 저금통
  const answers = [
    { tap: '시작하기' }, { wait: 500 }, { type: '26', at: [100, 221], delay: 0 },
    { tap: '다음', role: 'button' }, { tap: '목돈을 모으고', role: 'button' }, { tap: '다음', role: 'button' }, { tap: '1~3년', role: 'button' },
    { tap: '다음', role: 'button' }, { tap: '10% 정도', role: 'button' }, { tap: '다음', role: 'button' }, { tap: '예금이나 적금만', role: 'button' },
    { tap: '다음', role: 'button' }, { tap: '3달 생활비 넘게', role: 'button' }, { tap: '다음', role: 'button' }, { tap: '10~50%', role: 'button' },
    { tap: '결과 보기', role: 'button' }, { wait: 1800 },
  ];
  for (const a of answers) await run(page, a, { fast: true });
  await page.mouse.move(-10, -10);
  await page.screenshot({ path: join(STORE, 'shot1_result.png') });
  await run(page, { tap: '나에게 맞는 상품 보기', role: 'button' });
  await page.waitForTimeout(3500);
  await page.mouse.move(-10, -10);
  await page.screenshot({ path: join(STORE, 'shot2_list.png') });
  // 상품 카드가 보일 때까지 내린다
  for (let i = 0; i < 6; i++) {
    await run(page, { scroll: 300 });
    await page.waitForTimeout(400);
    try { await run(page, { tap: '핑크스파이더스', role: 'button' }); break; } catch (e) { if (i === 5) throw e; }
  }
  await page.waitForTimeout(1800);
  await page.mouse.move(-10, -10);
  await page.screenshot({ path: join(STORE, 'shot3_detail.png') });

  const shot = await browser.newPage({ viewport: { width: 1600, height: 1000 } });
  await shot.goto('http://127.0.0.1:8093/store_page.html');
  await shot.waitForTimeout(800);
  await shot.screenshot({ path: join(STORE, 'store_page.png') });
  console.log('docs/store_page: shot1_result · shot2_list · shot3_detail · store_page.png 다시 찍음');
} finally {
  await browser.close();
  app.close();
  store.close();
  json.kill();
  try { execFileSync('cmd', ['/c', `for /f "tokens=5" %p in ('netstat -ano ^| findstr :3000 ^| findstr LISTENING') do taskkill /PID %p /F`], { stdio: 'ignore' }); } catch {}
}
