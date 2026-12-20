// 예시 목소리: Windows 한국어 음성(Microsoft Heami)으로 대본을 읽어 takes/sample 에 넣는다.
// [[신호]]마다 조각을 따로 읽어 이어 붙이므로, 신호 시각이 정확하다.
// 실제 영상은 내 목소리(takes/voice)로 만든다. 이건 길이·흐름을 미리 보는 용도.
import { execFileSync } from 'node:child_process';
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { HERE, duration, loadScript, splitNarration } from './lib.mjs';

const out = join(HERE, 'takes', 'sample');
const tmp = join(HERE, 'out', 'tts');
mkdirSync(out, { recursive: true });
mkdirSync(tmp, { recursive: true });

const only = process.argv[2];
const jobs = [];
for (const scene of loadScript().scenes) {
  if (only && scene.id !== only) continue;
  const { parts } = splitNarration(scene.narration);
  parts.forEach((text, i) => jobs.push({ scene: scene.id, i, text, file: join(tmp, `${scene.id}-${i}.wav`) }));
}
writeFileSync(join(tmp, 'jobs.json'), JSON.stringify(jobs), 'utf8');

const ps = `
Add-Type -AssemblyName System.Speech
$s = New-Object System.Speech.Synthesis.SpeechSynthesizer
$s.SelectVoice('Microsoft Heami Desktop')
$s.Rate = 1
$jobs = Get-Content -Raw -Encoding UTF8 '${join(tmp, 'jobs.json')}' | ConvertFrom-Json
foreach ($j in $jobs) {
  $s.SetOutputToWaveFile($j.file)
  if ($j.text.Trim().Length -gt 0) { $s.Speak($j.text) } else { $s.Speak(' ') }
}
$s.SetOutputToNull()
`;
writeFileSync(join(tmp, 'tts.ps1'), '\uFEFF' + ps, 'utf8');
console.log(`음성 ${jobs.length}조각 만드는 중…`);
execFileSync('powershell', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', join(tmp, 'tts.ps1')], { stdio: 'inherit' });

// 장면마다 조각 사이에 0.35초 쉼을 두고 이어 붙인다. 신호 = 다음 조각이 시작되는 때
const GAP = 0.35;
for (const id of [...new Set(jobs.map((j) => j.scene))]) {
  const pieces = jobs.filter((j) => j.scene === id);
  const cues = [];
  let t = 0;
  const inputs = [];
  const filters = [];
  pieces.forEach((p, i) => {
    if (i > 0) cues.push(Number(t.toFixed(3)));
    inputs.push('-i', p.file);
    filters.push(`[${i}:a]aresample=48000,apad=pad_dur=${GAP}[a${i}]`);
    t += duration(p.file) + GAP;
  });
  const file = join(out, `${id}.wav`);
  execFileSync('ffmpeg', ['-loglevel', 'error', '-y', ...inputs, '-filter_complex',
    `${filters.join(';')};${pieces.map((_, i) => `[a${i}]`).join('')}concat=n=${pieces.length}:v=0:a=1[out]`,
    '-map', '[out]', '-ac', '1', file]);
  writeFileSync(join(out, `${id}.json`), JSON.stringify({ cues, duration: duration(file), source: 'sample' }, null, 2));
  console.log(`${id}: ${duration(file).toFixed(1)}초, 신호 ${cues.length}개`);
}
