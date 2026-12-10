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

test('로고의 대표 색은 회색·흰색을 빼고 진한 색', async () => {
  const { brandColor, themeColor } = await import('./png.mjs');
  const px = (r, g, b, a = 255) => [r, g, b, a];
  const pixels = [
    ...Array(50).fill(px(245, 245, 245)), // 회색 바탕
    ...Array(20).fill(px(255, 220, 220)), // 연한 분홍
    ...Array(15).fill(px(220, 20, 40)), // 진한 빨강 (마크)
  ];
  const image = { width: pixels.length, height: 1, rgba: Buffer.from(pixels.flat()) };
  assert.equal(brandColor(image), '#DC1428');
  assert.equal(themeColor('<meta name="theme-color" content="#1f5fd6">'), '#1F5FD6');
  assert.equal(themeColor('<html></html>'), null);
});
