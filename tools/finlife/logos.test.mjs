import { test } from 'node:test';
import assert from 'node:assert/strict';

import { iconCandidates, pngSize } from './logos.mjs';

test('큰 apple-touch-icon을 먼저, .ico는 빼고 고른다', () => {
  const html = `
    <link rel="shortcut icon" href="/favicon.ico">
    <link rel="icon" type="image/png" sizes="32x32" href="/img/icon32.png">
    <link rel="apple-touch-icon" sizes="180x180" href="https://cdn.bank.kr/touch.png">
    <link rel="stylesheet" href="/a.css">`;
  assert.deepEqual(iconCandidates(html, 'https://www.bank.kr/main/index.do'), [
    'https://cdn.bank.kr/touch.png',
    'https://www.bank.kr/img/icon32.png',
  ]);
});

test('PNG만 크기를 읽는다', () => {
  const png = Buffer.alloc(24);
  Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]).copy(png);
  png.writeUInt32BE(180, 16);
  png.writeUInt32BE(180, 20);
  assert.deepEqual(pngSize(png), [180, 180]);
  assert.equal(pngSize(Buffer.from('<html>not an image</html>')), null);
});
