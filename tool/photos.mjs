// art/ 의 원본 사진을 줄여 assets/photo 에 넣는다. 글자 자리의 대비가 모자라면 밝기를 꼭 필요한 만큼만 바꾼다.
//   node tool/photos.mjs            → Photo 에 적을 바탕색과 글자색을 함께 출력
import { execFileSync } from 'node:child_process';
import { mkdirSync, readdirSync } from 'node:fs';

const lin = (c) => ((c /= 255) <= 0.03928 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4);
const lum = (r, g, b) => 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b) + 0.05;
const INK = lum(0x33, 0x23, 0x1a), CREAM = lum(0xff, 0xf8, 0xec), NEED = 4.7;

function measure(file, gamma) {
  const today = file.startsWith('today'), W = today ? 150 : 100, H = today ? 100 : 150;
  const b = execFileSync('ffmpeg', ['-v', 'error', '-i', `art/${file}`, '-vf', `eq=gamma=${gamma},scale=${W}:${H}`, '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-']);
  const l = [], sum = [0, 0, 0];
  for (let y = 0; y < H * (today ? 0.5 : 0.6); y++)
    for (let x = 0; x < W * (today ? 0.55 : 1); x++) {
      const i = (y * W + x) * 3;
      l.push(lum(b[i], b[i + 1], b[i + 2]));
      for (let k = 0; k < 3; k++) sum[k] += b[i + k];
    }
  l.sort((a, c) => a - c);
  const tone = sum.map((v) => Math.round(v / l.length).toString(16).padStart(2, '0')).join('').toUpperCase();
  return { ink: l[Math.floor(l.length * 0.02)] / INK, cream: CREAM / l[Math.floor(l.length * 0.98)], tone };
}

mkdirSync('assets/photo', { recursive: true });
for (const file of readdirSync('art').filter((f) => /^(today|verse)_.*\.png$/.test(f))) {
  const m = measure(file, 1), night = /today_(night|snow|stove)/.test(file), dark = night || m.cream > m.ink;
  let gamma = 1, r = m;
  while ((dark ? r.cream : r.ink) < NEED && gamma > 0.4 && gamma < 2) r = measure(file, (gamma = +(gamma + (dark ? -0.05 : 0.05)).toFixed(2)));
  const name = file.slice(0, -4);
  execFileSync('ffmpeg', ['-v', 'error', '-y', '-i', `art/${file}`, '-vf', `eq=gamma=${gamma}${file.startsWith('today') ? ',scale=1320:-1' : ''}`, '-c:v', 'libwebp', '-quality', '82', `assets/photo/${name}.webp`]);
  console.log(`${name.split('_')[1]}('${name}', Color(0xFF${r.tone})${dark ? ', dark: true' : ''}),  // 밝기 ${gamma} 대비 ${(dark ? r.cream : r.ink).toFixed(1)}`);
}
