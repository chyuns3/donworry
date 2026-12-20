// 영상 도구가 함께 쓰는 것: 대본 읽기, [[신호]] 나누기, 길이 재기, 정적 파일 서버
import { execFileSync } from 'node:child_process';
import { createReadStream, existsSync, readFileSync, statSync } from 'node:fs';
import { createServer } from 'node:http';
import { extname, join, normalize } from 'node:path';
import { fileURLToPath } from 'node:url';

export const HERE = fileURLToPath(new URL('.', import.meta.url));
export const ROOT = join(HERE, '..', '..');

export function loadScript() {
  return JSON.parse(readFileSync(join(HERE, 'script.json'), 'utf8'));
}

/** "말 [[신호]] 말" → { parts: ['말', '말'], cues: ['신호'] } */
export function splitNarration(text) {
  const cues = [];
  const parts = text.split(/\[\[([^\]]*)\]\]/).filter((_, i) => {
    return i % 2 === 0;
  });
  for (const m of text.matchAll(/\[\[([^\]]*)\]\]/g)) cues.push(m[1]);
  return { parts: parts.map((p) => p.trim()), cues };
}

/** 오디오·영상 길이(초) */
export function duration(file) {
  const out = execFileSync('ffprobe', ['-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', file]).toString();
  return Number(out.trim());
}

const TYPES = {
  '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.mjs': 'text/javascript', '.json': 'application/json; charset=utf-8',
  '.css': 'text/css', '.png': 'image/png', '.jpg': 'image/jpeg', '.svg': 'image/svg+xml', '.wasm': 'application/wasm',
  '.mp4': 'video/mp4', '.webm': 'audio/webm', '.wav': 'audio/wav', '.ttf': 'font/ttf', '.otf': 'font/otf', '.ico': 'image/x-icon',
  '.pdf': 'application/pdf', '.txt': 'text/plain; charset=utf-8', '.log': 'text/plain; charset=utf-8',
};

/** dir 아래 파일을 그대로 내주는 서버. handler가 true를 돌려주면 그 요청은 끝난 것.
 *  /docs/ 로 시작하면 저장소의 docs 폴더에서 내준다 (슬라이드의 스토어 이미지 등) */
export function serveStatic(dir, port, handler) {
  const server = createServer(async (req, res) => {
    try {
      if (handler && (await handler(req, res))) return;
      const url = new URL(req.url, 'http://x');
      const docs = url.pathname.startsWith('/docs/') && dir === HERE;
      const base = docs ? join(ROOT, 'docs') : dir;
      let path = normalize(join(base, decodeURIComponent(docs ? url.pathname.slice(5) : url.pathname)));
      if (!path.startsWith(normalize(base))) { res.writeHead(403).end(); return; }
      if (existsSync(path) && statSync(path).isDirectory()) path = join(path, 'index.html');
      if (!existsSync(path)) { res.writeHead(404).end('not found'); return; }
      const size = statSync(path).size;
      const type = TYPES[extname(path).toLowerCase()] ?? 'application/octet-stream';
      const range = req.headers.range?.match(/bytes=(\d*)-(\d*)/);
      if (range) {
        const start = Number(range[1] || 0);
        const end = range[2] ? Number(range[2]) : size - 1;
        res.writeHead(206, { 'Content-Type': type, 'Content-Range': `bytes ${start}-${end}/${size}`, 'Accept-Ranges': 'bytes', 'Content-Length': end - start + 1, 'Cache-Control': 'no-store' });
        createReadStream(path, { start, end }).pipe(res);
      } else {
        res.writeHead(200, { 'Content-Type': type, 'Content-Length': size, 'Accept-Ranges': 'bytes', 'Cache-Control': 'no-store' });
        createReadStream(path).pipe(res);
      }
    } catch (e) {
      res.writeHead(500).end(String(e));
    }
  });
  return new Promise((resolve) => server.listen(port, '127.0.0.1', () => resolve(server)));
}
