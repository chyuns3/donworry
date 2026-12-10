// 로고에서 대표 색을 뽑으려고 쓰는 작은 PNG 읽기 (8비트, 비월 아님: 회색·RGB·팔레트·알파).
import { inflateSync } from 'node:zlib';

const SIG = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];

/** PNG면 [너비, 높이], 아니면 null */
export function pngSize(buf) {
  if (!buf || buf.length < 24 || SIG.some((b, i) => buf[i] !== b)) return null;
  return [buf.readUInt32BE(16), buf.readUInt32BE(20)];
}

/** RGBA 픽셀로 푼다. 못 읽는 형식이면 null. */
export function decodePng(buf) {
  if (!pngSize(buf)) return null;
  let width = 0;
  let height = 0;
  let depth = 0;
  let type = 0;
  let interlace = 0;
  let palette = null;
  let alpha = null;
  const idat = [];
  for (let at = 8; at < buf.length; ) {
    const len = buf.readUInt32BE(at);
    const name = buf.toString('latin1', at + 4, at + 8);
    const data = buf.subarray(at + 8, at + 8 + len);
    if (name === 'IHDR') {
      width = data.readUInt32BE(0);
      height = data.readUInt32BE(4);
      depth = data[8];
      type = data[9];
      interlace = data[12];
    } else if (name === 'PLTE') palette = data;
    else if (name === 'tRNS') alpha = data;
    else if (name === 'IDAT') idat.push(data);
    else if (name === 'IEND') break;
    at += 12 + len;
  }
  const channels = { 0: 1, 2: 3, 3: 1, 4: 2, 6: 4 }[type];
  if (depth !== 8 || interlace !== 0 || !channels) return null;
  const raw = inflateSync(Buffer.concat(idat));
  const stride = width * channels;
  const out = Buffer.alloc(width * height * 4);
  let prev = Buffer.alloc(stride);
  for (let y = 0; y < height; y++) {
    const filter = raw[y * (stride + 1)];
    const line = Buffer.from(raw.subarray(y * (stride + 1) + 1, (y + 1) * (stride + 1)));
    for (let i = 0; i < stride; i++) {
      const a = i >= channels ? line[i - channels] : 0;
      const b = prev[i];
      const c = i >= channels ? prev[i - channels] : 0;
      let add = 0;
      if (filter === 1) add = a;
      else if (filter === 2) add = b;
      else if (filter === 3) add = (a + b) >> 1;
      else if (filter === 4) {
        const p = a + b - c;
        const pa = Math.abs(p - a);
        const pb = Math.abs(p - b);
        const pc = Math.abs(p - c);
        add = pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
      }
      line[i] = (line[i] + add) & 0xff;
    }
    for (let x = 0; x < width; x++) {
      const o = (y * width + x) * 4;
      const s = x * channels;
      if (type === 6) line.copy(out, o, s, s + 4);
      else if (type === 2) {
        line.copy(out, o, s, s + 3);
        out[o + 3] = 255;
      } else if (type === 0 || type === 4) {
        out[o] = out[o + 1] = out[o + 2] = line[s];
        out[o + 3] = type === 4 ? line[s + 1] : 255;
      } else {
        const k = line[s];
        palette.copy(out, o, k * 3, k * 3 + 3);
        out[o + 3] = alpha && k < alpha.length ? alpha[k] : 255;
      }
    }
    prev = line;
  }
  return { width, height, rgba: out };
}

/** 로고의 대표 색 (흰색·검정·회색·투명은 빼고, 많고 진한 색). 없으면 null. '#RRGGBB' */
export function brandColor(image) {
  if (!image) return null;
  const count = new Map();
  const { rgba } = image;
  for (let i = 0; i < rgba.length; i += 4) {
    const [r, g, b, a] = [rgba[i], rgba[i + 1], rgba[i + 2], rgba[i + 3]];
    if (a < 200) continue;
    const max = Math.max(r, g, b);
    const min = Math.min(r, g, b);
    if (max - min < 40 || max < 40 || min > 170) continue; // 회색·검정·흰색·연한 바탕색
    const key = ((r >> 4) << 8) | ((g >> 4) << 4) | (b >> 4); // 비슷한 색끼리 묶기
    const c = count.get(key) ?? { n: 0, w: 0, r: 0, g: 0, b: 0 };
    c.n++;
    c.w += max - min; // 연한 바탕색보다 진한 글자·마크 색을 고르게
    c.r += r;
    c.g += g;
    c.b += b;
    count.set(key, c);
  }
  const best = [...count.values()].sort((x, y) => y.w - x.w)[0];
  if (!best) return null;
  const hex = (v) => Math.round(v / best.n).toString(16).padStart(2, '0');
  return `#${hex(best.r)}${hex(best.g)}${hex(best.b)}`.toUpperCase();
}

/** HTML의 <meta name="theme-color">. 없으면 null. */
export function themeColor(html) {
  const tag = String(html).match(/<meta[^>]+name=["']theme-color["'][^>]*>/i)?.[0];
  const color = tag?.match(/content=["']\s*(#[0-9a-f]{6})/i)?.[1];
  return color ? color.toUpperCase() : null;
}
