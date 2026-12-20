// 녹음 스튜디오: http://localhost:4100
// 장면마다 대본을 보며 녹음하고, [[신호]] 자리에서 스페이스바를 누른다.
// 녹음은 takes/voice/<장면>.wav 와 .json(신호 시각)으로 저장되고, '영상 만들기'로 render.mjs를 돌린다.
import { execFileSync, spawn } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, renameSync, rmSync, writeFileSync, appendFileSync } from 'node:fs';
import { join } from 'node:path';
import { HERE, duration, loadScript, serveStatic, splitNarration } from './lib.mjs';

const PORT = 4100;
const VOICE = join(HERE, 'takes', 'voice');
const SAMPLE = join(HERE, 'takes', 'sample');
mkdirSync(VOICE, { recursive: true });
let render = { running: false, started: null, code: null };
const LOG = join(HERE, 'out', 'render.log');

const readBody = (req) => new Promise((res, rej) => {
  const chunks = [];
  req.on('data', (c) => chunks.push(c));
  req.on('end', () => res(Buffer.concat(chunks)));
  req.on('error', rej);
});
const json = (res, data, code = 200) => {
  res.writeHead(code, { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' });
  res.end(JSON.stringify(data));
};
const info = (dir, id) => {
  const meta = join(dir, `${id}.json`);
  return existsSync(meta) ? JSON.parse(readFileSync(meta, 'utf8')) : null;
};

await serveStatic(HERE, PORT, async (req, res) => {
  const url = new URL(req.url, 'http://x');
  if (url.pathname === '/') { res.writeHead(302, { Location: '/studio.html' }).end(); return true; }
  if (!url.pathname.startsWith('/api/')) return false;
  const id = url.searchParams.get('id');
  if (id && !/^s\d\d$/.test(id)) { json(res, { error: 'bad id' }, 400); return true; }

  if (url.pathname === '/api/state') {
    const scenes = loadScript().scenes.map((s) => ({
      id: s.id, voice: info(VOICE, s.id), sample: info(SAMPLE, s.id),
      cues: splitNarration(s.narration).cues.length,
    }));
    json(res, {
      scenes, render: { ...render, log: existsSync(LOG) ? readFileSync(LOG, 'utf8').split('\n').slice(-30).join('\n') : '' },
      video: existsSync(join(HERE, 'out', 'donworry.mp4')), sampleVideo: existsSync(join(HERE, 'out', 'donworry-sample.mp4')),
    });
    return true;
  }
  if (url.pathname === '/api/take' && req.method === 'POST') {
    const body = await readBody(req);
    const cues = JSON.parse(decodeURIComponent(req.headers['x-cues'] ?? '[]'));
    const raw = join(VOICE, `${id}.webm`);
    writeFileSync(raw, body);
    const wav = join(VOICE, `${id}.wav`);
    // 앞뒤 무음은 그대로 두고(신호 시각이 어긋나지 않게) 소리만 고르게
    execFileSync('ffmpeg', ['-loglevel', 'error', '-y', '-i', raw, '-af', 'highpass=f=70,loudnorm=I=-16:TP=-1.5:LRA=11', '-ar', '48000', '-ac', '1', wav]);
    const d = duration(wav);
    writeFileSync(join(VOICE, `${id}.json`), JSON.stringify({ cues, duration: d, source: 'voice', at: new Date().toISOString() }, null, 2));
    json(res, { ok: true, duration: d });
    return true;
  }
  if (url.pathname === '/api/take' && req.method === 'DELETE') {
    for (const ext of ['webm', 'wav', 'json']) rmSync(join(VOICE, `${id}.${ext}`), { force: true });
    json(res, { ok: true });
    return true;
  }
  if (url.pathname === '/api/render' && req.method === 'POST') {
    if (render.running) { json(res, { error: '이미 만드는 중이에요' }, 409); return true; }
    writeFileSync(LOG, '');
    render = { running: true, started: Date.now(), code: null };
    const child = spawn(process.execPath, [join(HERE, 'render.mjs')], { cwd: HERE });
    const write = (d) => appendFileSync(LOG, d.toString().replace(/\(node:\d+\) \[DEP0190\].*\n|\(Use `node --trace-deprecation.*\n/g, ''));
    child.stdout.on('data', write);
    child.stderr.on('data', write);
    child.on('close', (code) => { render = { ...render, running: false, code }; });
    json(res, { ok: true });
    return true;
  }
  json(res, { error: 'not found' }, 404);
  return true;
});
console.log(`녹음 스튜디오: http://localhost:${PORT}  (끝내려면 Ctrl+C)`);
