// 앱에 넣을 말씀 데이터와 검수용 문서 만들기: node build_verses.mjs [bible_krv.json 경로]
import fs from 'node:fs';
import path from 'node:path';
import {ROOT, readJson, readLines, parseRef} from './common.mjs';
const src = process.argv[2] ?? path.join(ROOT, '../easy_bible_app/assets/bible_krv.json');
const krv = JSON.parse(fs.readFileSync(src, 'utf8'));
const cross = readJson('data/crosscheck.json'), themes = readJson('data/themes.json'), guards = readJson('data/guards.json');
// 올인바이블 본문의 누락·오타는 대조본으로 바꾼다
for (const k of readJson('data/krv_fixes.json')) krv[k] = cross[k][0];
// 옛 맞춤법(찌니라 등)과 띄어쓰기 차이는 같은 본문으로 본다
const norm = s => s.replace(/찌/g, '지').replace(/찐/g, '진').replace(/찔/g, '질').replace(/일찌기|일지기/g, '일찍이').replace(/파숫군/g, '파수꾼').replace(/사냥군/g, '사냥꾼').replace(/쌔/g, '새').replace(/세째/g, '셋째').replace(/네째/g, '넷째').replace(/[^가-힣]/g, '');
const errors = [], diffs = [], seen = new Set(), out = [];
const check = (k, where) => {
  const t = krv[k];
  if (!t) { errors.push(`${where}: 본문 없음 ${k}`); return ''; }
  const refs = (cross[k] ?? []).filter(Boolean);
  if (!refs.length) diffs.push(`${where} ${k}: 대조본 없음`);
  else if (!refs.some(r => norm(r) === norm(t))) diffs.push(`${where} ${k}\n    앱   ${t}\n    대조 ${refs[0]}`);
  return t.trim();
};
for (const v of readLines('data/verses.jsonl')) {
  if (seen.has(v.r)) errors.push(`중복 ${v.r}`); seen.add(v.r);
  for (const [t, n] of Object.entries(v.t)) if (!themes[t] || n < 1 || n > 3) errors.push(`${v.r}: 주제 ${t}:${n}`);
  for (const x of v.h) if (!guards[x] || !v.g || v.x.includes(x)) errors.push(`${v.r}: 위로 대상 ${x}`);
  for (const x of v.x) if (!guards[x]) errors.push(`${v.r}: 회피 ${x}`);
  if (v.w.length < 3 || !v.c || !v.q) errors.push(`${v.r}: 설명/해설/질문 부족`);
  const {book, ch, from, to} = parseRef(v.r), at = n => `${book}${ch}:${n}`;
  const text = []; for (let n = from; n <= to; n++) text.push(check(at(n), '본문'));
  const around = ns => ns.filter(n => krv[at(n)]).map(n => ({n, text: check(at(n), '문맥')}));
  out.push({ref: v.r, text: text.join(' '), before: around([from - 2, from - 1]), after: around([to + 1, to + 2]),
    themes: v.t, situations: v.w, context: v.c, question: v.q, avoid: v.x, gentle: v.g === true, helps: v.h, somber: v.s, reviewed: v.ok === true});
}
if (diffs.length) console.log(`본문 불일치 ${diffs.length}건\n  ` + diffs.join('\n  '));
const bodyDiff = diffs.filter(d => d.startsWith('본문'));
if (errors.length || bodyDiff.length) { console.error('실패:', errors.join('\n'), `본문 불일치 ${bodyDiff.length}건`); process.exitCode = 1; }
else {
  fs.mkdirSync(path.join(ROOT, 'assets'), {recursive: true});
  fs.writeFileSync(path.join(ROOT, 'assets/verses.json'), JSON.stringify({translation: '성경전서 개역한글판 (대한성서공회)', verses: out}));
  fs.mkdirSync(path.join(ROOT, 'docs'), {recursive: true});
  const md = out.map((v, i) => `### ${i + 1}. ${v.ref} ${v.reviewed ? '(검수 완료)' : ''}\n\n${v.before.map(b => `${b.n} ${b.text}`).join('  \n')}\n\n**${v.text}**\n\n${v.after.map(b => `${b.n} ${b.text}`).join('  \n')}\n\n- 추천 상황: ${v.situations.join(' / ')}\n- 해설: ${v.context}\n- 묵상 질문: ${v.question}\n- 추천하지 않는 상황: ${v.avoid.map(x => guards[x].label).join(', ') || '없음'}\n- 힘든 상황에서도 추천: ${v.gentle ? '예' : '아니오'}\n- 특히 어울리는 처지: ${v.helps.map(x => guards[x].label).join(', ') || '없음'}\n- 검수: [ ] 적합  [ ] 수정  [ ] 제외  의견:\n`);
  fs.writeFileSync(path.join(ROOT, 'docs/verse_review.md'), `# 말씀 데이터 검수표\n\n해설과 추천 상황은 AI가 쓴 초안입니다. 문맥에 맞는지 확인해 주세요. 본문은 성경전서 개역한글판입니다.\n\n${md.join('\n')}`);
}
const cnt = {}; for (const v of out) for (const [t, n] of Object.entries(v.themes)) if (n === 3) cnt[t] = (cnt[t] ?? 0) + 1;
console.log(`구절 ${out.length}개, 주제별 핵심 구절:`, cnt, '없는 주제:', Object.keys(themes).filter(t => !cnt[t]));
