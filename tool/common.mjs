import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
export const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
export const readJson = f => JSON.parse(fs.readFileSync(path.join(ROOT, f), 'utf8'));
export const readLines = f => fs.readFileSync(path.join(ROOT, f), 'utf8').trim().split(/\r?\n/).map(l => JSON.parse(l));
/** "시127:3-4" -> {book, ch, from, to} */
export function parseRef(r) {
  const m = r.match(/^([가-힣]+)(\d+):(\d+)(?:-(\d+))?$/);
  if (!m) throw new Error(`잘못된 구절 표기: ${r}`);
  return {book: m[1], ch: +m[2], from: +m[3], to: +(m[4] ?? m[3])};
}
