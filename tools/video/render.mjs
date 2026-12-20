// 녹음(takes/voice, 없으면 takes/sample)에 맞춰 영상을 만든다.
//   node render.mjs            내 목소리 우선, 없는 장면은 예시 목소리
//   node render.mjs --sample   예시 목소리만 (예시 영상)
//   node render.mjs --only s06 한 장면만 다시
//   node render.mjs --build    앱 웹 빌드부터 다시
// 필요한 것: ffmpeg, Chrome, Flutter (빌드할 때). 3000번(json-server)이 비어 있어야 한다.
import { execFileSync, spawn } from 'node:child_process';
import { copyFileSync, existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { createConnection } from 'node:net';
import { join } from 'node:path';
import { chromium } from 'playwright-core';
import { enableSemantics, run } from './app-driver.mjs';
import { HERE, ROOT, duration, loadScript, serveStatic, splitNarration } from './lib.mjs';

const args = process.argv.slice(2);
const SAMPLE = args.includes('--sample');
const ONLY = args.includes('--only') ? args[args.indexOf('--only') + 1] : null;
const OUT = join(HERE, 'out');
const WORK = join(OUT, 'work');
mkdirSync(WORK, { recursive: true });

const LEAD = 0.4; // 장면 시작 뒤 말이 시작되기까지
const TAIL = 0.7; // 말이 끝난 뒤 남기는 시간
const PHONE = { x: 1180, y: 90, w: 420, h: 900 };
const log = (...a) => console.log(new Date().toLocaleTimeString('ko-KR'), ...a);
const ff = (a) => execFileSync('ffmpeg', ['-loglevel', 'error', '-y', ...a], { stdio: 'inherit' });
const sleepUntil = async (t) => { const d = t - performance.now(); if (d > 0) await new Promise((r) => setTimeout(r, d)); };

function portBusy(port) {
  return new Promise((res) => {
    const s = createConnection({ port, host: '127.0.0.1' }, () => { s.end(); res(true); });
    s.on('error', () => res(false));
  });
}

/** 장면의 녹음: 내 목소리(voice)가 있으면 그것, 아니면 예시(sample) */
function takeFor(id) {
  for (const kind of SAMPLE ? ['sample'] : ['voice', 'sample']) {
    const meta = join(HERE, 'takes', kind, `${id}.json`);
    if (!existsSync(meta)) continue;
    const info = JSON.parse(readFileSync(meta, 'utf8'));
    const audio = [`${id}.wav`, `${id}.webm`].map((f) => join(HERE, 'takes', kind, f)).find(existsSync);
    if (audio) return { kind, audio, cues: info.cues, length: duration(audio) };
  }
  throw new Error(`${id}: 녹음이 없어요. 먼저 npm run sample 또는 녹음 스튜디오에서 녹음하세요`);
}

async function main() {
  const script = loadScript();
  if (await portBusy(3000)) throw new Error('3000번에서 이미 json-server가 돌고 있어요. 끄고 다시 해 주세요 (영상용 json-server를 따로 띄워요)');

  const web = join(ROOT, 'build', 'web');
  if (args.includes('--build') || !existsSync(join(web, 'main.dart.js'))) {
    log('앱 웹 빌드 중… (flutter build web --release)');
    const flutter = process.env.FLUTTER ?? 'D:\\f\\flutter\\bin\\flutter.bat';
    execFileSync(flutter, ['build', 'web', '--release'], { cwd: ROOT, stdio: 'inherit', shell: true });
  }
  // 영상용 데이터: db.json 사본 (진단·관심 상품 쓰기가 원본에 남지 않게)
  copyFileSync(join(ROOT, 'db.json'), join(OUT, 'db-demo.json'));
  const json = spawn(`npx json-server --port 3000 "${join(OUT, 'db-demo.json')}"`, { shell: true, stdio: 'ignore' });
  const appServer = await serveStatic(web, 8090);
  const toolServer = await serveStatic(HERE, 8091);
  for (let i = 0; i < 60 && !(await portBusy(3000)); i++) await new Promise((r) => setTimeout(r, 250));

  const browser = await chromium.launch({ channel: 'chrome' });
  try {
    const shot = await browser.newPage({ viewport: { width: 1920, height: 1080 } });
    const parts = [];
    const finals = [];
    for (const scene of script.scenes) {
      const file = join(WORK, `${scene.id}.mp4`);
      if (ONLY && scene.id !== ONLY) { if (existsSync(file)) parts.push(file); continue; }
      const take = takeFor(scene.id);
      const { cues } = splitNarration(scene.narration);
      if (take.cues.length !== cues.length) log(`⚠ ${scene.id}: 신호 ${cues.length}개 중 ${take.cues.length}개만 눌렀어요. 빠진 신호는 바로 앞 신호 뒤에 붙여요`);
      const times = cues.map((_, i) => take.cues[i] ?? (take.cues[i - 1] ?? 0) + 1.5);
      log(`${scene.id} ${scene.title} — ${take.kind === 'voice' ? '내 목소리' : '예시 목소리'} ${take.length.toFixed(1)}초`);

      const png = (name) => join(WORK, `${scene.id}-${name}.png`);
      const grab = async (query, to, transparent = false) => {
        await shot.goto(`http://127.0.0.1:8091/slides.html?${query}`);
        await shot.waitForSelector('body[data-ready="1"]');
        await shot.screenshot({ path: to, omitBackground: transparent });
      };

      let D;
      if (scene.kind === 'slide') {
        D = LEAD + take.length + TAIL;
        const base = Math.max(0, scene.slide.builds.length - cues.length);
        const list = [];
        const marks = [0, ...times.map((t) => LEAD + t), D];
        for (let k = 0; k <= cues.length; k++) {
          await grab(`scene=${scene.id}&shown=${base + k}`, png(k));
          list.push(`file '${png(k).replace(/\\/g, '/')}'`, `duration ${(marks[k + 1] - marks[k]).toFixed(3)}`);
        }
        list.push(`file '${png(cues.length).replace(/\\/g, '/')}'`);
        finals.push(png(cues.length));
        writeFileSync(join(WORK, `${scene.id}.txt`), list.join('\n'));
        const audio = await prepAudio(take, D, scene.id);
        ff(['-f', 'concat', '-safe', '0', '-i', join(WORK, `${scene.id}.txt`), '-i', audio,
          '-vf', 'fps=30,format=yuv420p', '-c:v', 'libx264', '-crf', '20', '-preset', 'veryfast',
          '-c:a', 'aac', '-b:a', '160k', '-ar', '48000', '-ac', '2', '-t', D.toFixed(3), file]);
      } else {
        await grab(`scene=${scene.id}&layer=bg`, png('bg'));
        await grab(`scene=${scene.id}&layer=mask`, png('mask'), true);
        finals.push(png('bg'));
        const rec = await recordApp(browser, scene, times, take.length);
        D = rec.length;
        const audio = await prepAudio(take, D, scene.id);
        ff(['-loop', '1', '-i', png('bg'), '-ss', rec.offset.toFixed(3), '-i', rec.video, '-loop', '1', '-i', png('mask'), '-i', audio,
          '-filter_complex', `[1:v]setpts=PTS-STARTPTS,scale=${PHONE.w}:${PHONE.h},fps=30[ph];[0:v][ph]overlay=${PHONE.x}:${PHONE.y}[a];[a][2:v]overlay=0:0,format=yuv420p[v]`,
          '-map', '[v]', '-map', '3:a', '-c:v', 'libx264', '-crf', '20', '-preset', 'veryfast',
          '-c:a', 'aac', '-b:a', '160k', '-ar', '48000', '-ac', '2', '-t', D.toFixed(3), '-r', '30', file]);
      }
      parts.push(file);
      log(`  → ${D.toFixed(1)}초`);
    }

    // 이어 붙이기
    const name = SAMPLE ? 'donworry-sample.mp4' : 'donworry.mp4';
    writeFileSync(join(WORK, 'all.txt'), parts.map((p) => `file '${p.replace(/\\/g, '/')}'`).join('\n'));
    ff(['-f', 'concat', '-safe', '0', '-i', join(WORK, 'all.txt'), '-c', 'copy', '-movflags', '+faststart', join(OUT, name)]);
    const total = duration(join(OUT, name));
    log(`완성: out/${name} (${Math.floor(total / 60)}분 ${Math.round(total % 60)}초)${total > 360 ? '  ⚠ 6분이 넘어요' : ''}`);

    // 발표 자료 PDF (슬라이드 마지막 모습)
    if (!ONLY) {
      const pdf = await browser.newPage();
      await pdf.setContent(`<style>@page{size:1920px 1080px;margin:0}body{margin:0}img{width:1920px;height:1080px;display:block;page-break-after:always}</style>` +
        finals.map((f) => `<img src="data:image/png;base64,${readFileSync(f).toString('base64')}">`).join(''));
      await pdf.pdf({ path: join(OUT, 'slides.pdf'), width: '1920px', height: '1080px', printBackground: true });
      log('발표 자료: out/slides.pdf');
    }
  } finally {
    await browser.close();
    appServer.close();
    toolServer.close();
    json.kill();
    if (process.platform === 'win32') try { execFileSync('cmd', ['/c', `for /f "tokens=5" %p in ('netstat -ano ^| findstr :3000 ^| findstr LISTENING') do taskkill /PID %p /F`], { stdio: 'ignore' }); } catch {}
  }
}

/** 앞에 LEAD만큼 쉬고, D초가 되게 뒤를 채운 오디오 */
async function prepAudio(take, D, id) {
  const to = join(WORK, `${id}.wav`);
  ff(['-i', take.audio, '-af', `adelay=${Math.round(LEAD * 1000)}:all=1,apad`, '-ar', '48000', '-ac', '2', '-t', D.toFixed(3), to]);
  return to;
}

/** 앱을 띄우고 신호 시각마다 동작을 하며 화면을 녹화한다.
 *  Chrome 화면 중계(screencast)로 바뀐 장면만 받아, 받은 시각 그대로 이어 붙인다. */
async function recordApp(browser, scene, times, speech) {
  const dir = join(WORK, `${scene.id}-frames`);
  rmSync(dir, { recursive: true, force: true });
  mkdirSync(dir, { recursive: true });
  const context = await browser.newContext({ viewport: { width: PHONE.w, height: PHONE.h }, deviceScaleFactor: 2 });
  const page = await context.newPage();
  await page.goto('http://127.0.0.1:8090/');
  await page.waitForTimeout(4000);
  await enableSemantics(page);
  for (const a of scene.app.setup ?? []) await run(page, a, { fast: true });
  await page.waitForTimeout(600);

  const frames = [];
  const cdp = await context.newCDPSession(page);
  cdp.on('Page.screencastFrame', ({ data, metadata, sessionId }) => {
    const f = join(dir, `${String(frames.length).padStart(5, '0')}.jpg`);
    writeFileSync(f, Buffer.from(data, 'base64'));
    frames.push({ ts: metadata.timestamp, file: f });
    cdp.send('Page.screencastFrameAck', { sessionId }).catch(() => {});
  });
  await cdp.send('Page.startScreencast', { format: 'jpeg', quality: 92, maxWidth: PHONE.w * 2, maxHeight: PHONE.h * 2 });
  await page.waitForTimeout(400);
  // 첫 화면을 꼭 받도록 살짝 그려지게 한다
  await page.mouse.move(5, 5);
  await page.waitForTimeout(300);

  const t0 = performance.now();
  const wall0 = Date.now() / 1000;
  for (const a of scene.app.first ?? []) await run(page, a);
  for (let i = 0; i < times.length; i++) {
    await sleepUntil(t0 + (LEAD + times[i]) * 1000);
    for (const a of scene.app.cues[i] ?? []) await run(page, a);
  }
  const end = Math.max(t0 + (LEAD + speech + TAIL) * 1000, performance.now() + 1200);
  await sleepUntil(end);
  await cdp.send('Page.stopScreencast');
  await context.close();
  const length = (end - t0) / 1000;

  // 받은 시각(초) → 장면 안의 시각. t0 전에 받은 마지막 장면을 처음 모습으로 쓴다
  const at = frames.map((f) => ({ ...f, t: f.ts - wall0 }));
  let first = at.filter((f) => f.t <= 0).pop() ?? at[0];
  const used = [{ ...first, t: 0 }, ...at.filter((f) => f.t > 0 && f.t < length)];
  const list = [];
  used.forEach((f, i) => {
    const next = i + 1 < used.length ? used[i + 1].t : length;
    list.push(`file '${f.file.replace(/\\/g, '/')}'`, `duration ${Math.max(0.001, next - f.t).toFixed(3)}`);
  });
  list.push(`file '${used[used.length - 1].file.replace(/\\/g, '/')}'`);
  writeFileSync(join(dir, 'list.txt'), list.join('\n'));
  const video = join(WORK, `${scene.id}-phone.mp4`);
  ff(['-f', 'concat', '-safe', '0', '-i', join(dir, 'list.txt'), '-vf', 'fps=30,format=yuv420p', '-c:v', 'libx264', '-crf', '16', '-preset', 'veryfast', '-t', length.toFixed(3), video]);
  log(`  화면 ${used.length}장면 받음`);
  return { video, offset: 0, length };
}

main().catch((e) => { console.error('✖', e.message); process.exitCode = 1; });
