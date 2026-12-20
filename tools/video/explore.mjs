// 개발용: 단계를 실행하고 화면 이름을 뽑는다. node explore.mjs '[{"tap":"시작하기"}]'
import { chromium } from 'playwright-core';
import { enableSemantics, names, tap, scroll, typeInto, find } from './app-driver.mjs';
import { readFileSync } from 'node:fs';
const arg = process.argv[2] ?? '[]';
const steps = JSON.parse(arg.endsWith('.json') ? readFileSync(arg, 'utf8') : arg);
const browser = await chromium.launch({ channel: 'chrome' });
const page = await browser.newPage({ viewport: { width: 420, height: 900 } });
await page.goto('http://localhost:8080');
await page.waitForTimeout(3500);
await enableSemantics(page);
for (const s of steps) {
  if (s.tap) await tap(page, s.tap, { role: s.role, nth: s.nth });
  if (s.scroll) await scroll(page, s.scroll);
  if (s.type) await typeInto(page, s.at ?? await find(page, s.field), s.type);
  await page.waitForTimeout(s.wait ?? 1200);
}
for (const n of await names(page)) console.log(`${n.y}\t${n.role}\t${n.text.replace(/\n/g, ' / ').slice(0, 90)}`);
await page.screenshot({ path: process.argv[3] ?? 'out/explore.png' });
await browser.close();
