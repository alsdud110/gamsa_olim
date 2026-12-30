// 개역한글 대조본 만들기: node make_crosscheck.mjs <올인바이블 bible_krv.json> <bible-db/data/krv 폴더>
// 결과(data/crosscheck.json)에는 쓰는 구절과 앞뒤 2절만 담는다. 구절을 추가하면 다시 실행한다.
import fs from 'node:fs';
import path from 'node:path';
import {ROOT, readLines, parseRef} from './common.mjs';
const [, , krvFile, dir] = process.argv;
const keys = Object.keys(JSON.parse(fs.readFileSync(krvFile, 'utf8')));
const books = [...new Set(keys.map(k => k.match(/^\D+/)[0]))];
if (books.length !== 66) throw new Error('책이 66권이 아님');
const load = f => new Map(fs.readFileSync(path.join(dir, f), 'utf8').trim().split('\n').map(l => {
  const v = JSON.parse(l); return [`${books[v.book - 1]}${v.chapter}:${v.verse}`, v.text];
}));
const a = load('krv_holybible.jsonl'), b = load('krv_bskorea.jsonl'), out = {};
for (const {r} of readLines('data/verses.jsonl')) {
  const {book, ch, from, to} = parseRef(r);
  for (let n = from - 2; n <= to + 2; n++) {
    const k = `${book}${ch}:${n}`;
    if (a.has(k) || b.has(k)) out[k] = [a.get(k) ?? null, b.get(k) ?? null];
  }
}
fs.writeFileSync(path.join(ROOT, 'data/crosscheck.json'), JSON.stringify(out, null, 1));
console.log('대조본', Object.keys(out).length, '절');
