// node hard_eval.mjs <e5|eg2> : 힘든 상황 감지율과, 그때의 추천 결과
import fs from 'node:fs';
import path from 'node:path';
import {ROOT, readJson, readLines} from './common.mjs';
import {embedder} from './embed.mjs';
import {train, predict} from './head.mjs';
import {dot, zscore, covers, triggered, score, rank} from './engine.mjs';
const which = process.argv[2] ?? 'e5', E = await embedder(which), W = which === 'e5' ? {joint: .5, text: .4, theme: 8, min: 0} : {joint: 0, text: .2, theme: 4, min: 1};
const {verses: V} = readJson('assets/verses.json'), T = Object.keys(readJson('data/themes.json')), guards = readJson('data/guards.json'), G = Object.keys(guards);
// a.jsonl은 평범한 화자들의 문장이라 '괜찮음' 예시로 함께 쓴다
const hs = [...readLines('data/train/hardship.jsonl'), ...readLines('data/train/a.jsonl').map(x => ({text: x.text, guards: []}))], general = readLines('data/eval/gratitudes.jsonl'), hard = readLines('data/eval/hard.jsonl');
const tr = ['a', 'b'].flatMap(f => readLines(`data/train/${f}.jsonl`)), seen = new Set([...general, ...hard].flatMap(c => c.items.map(i => i.text)));
const h = hs.filter(x => !seen.has(x.text)), t = tr.filter(x => !seen.has(x.text));
const Hx = await E.query(h.map(x => x.text)), Tx = await E.query(t.map(x => x.text));
// 마지막 출력은 '어떤 어려움이든 있음'
const y = x => [...G.map(g => +x.guards.includes(g)), +(x.guards.length > 0)];
const folds = [0, 1, 2], cv = h.map(() => 0);
for (const f of folds) { const a = h.map((_, i) => i).filter(i => i % 3 !== f), m = train(a.map(i => Hx[i]), a.map(i => y(h[i])), {l2: 3e-4});
  h.forEach((_, i) => { if (i % 3 === f) cv[i] = predict(m, Hx[i])[G.length]; }); }
// 평범한 문장의 오탐이 10%를 넘지 않는 가장 낮은 문턱 (교차검증 안에서만 정한다)
const neg = cv.filter((_, i) => !h[i].guards.length).sort((a, b) => b - a), pos = cv.filter((_, i) => h[i].guards.length);
const th = neg[Math.floor(neg.length * .1)];
console.log(`== ${which} 문턱 ${th.toFixed(2)} (문장 단위 교차검증: 재현율 ${(100 * pos.filter(p => p >= th).length / pos.length).toFixed(0)}%, 오탐 10%)`);
const GH = train(Hx, h.map(y), {l2: 3e-4}), TH = train(Tx, t.map(x => T.map(k => +x.themes.includes(k))), {l2: 3e-4});
const vt = await E.doc(V.map(v => v.text)), own = [], sits = []; V.forEach((v, i) => v.situations.forEach(s => { sits.push(s); own.push(i); })); const ds = await E.doc(sits);
const sit = u => { const r = Array(V.length).fill(-1); ds.forEach((e, k) => { r[own[k]] = Math.max(r[own[k]], dot(u, e)); }); return zscore(r); };
async function recommend(c, useModel) {
  const texts = c.items.map(i => i.text), q = await E.query(texts), [j] = await E.query([texts.join('. ')]);
  const kw = triggered(texts, guards), p = q.map(u => predict(GH, u)), any = kw.length > 0 || p.some(x => x[G.length] >= th);
  const blocked = [...new Set([...kw, ...(useModel ? G.filter((_, k) => p.some(x => x[k] >= .3)) : [])])];
  const f = {joint: sit(j), sit: q.map(sit), text: q.map(u => zscore(vt.map(e => dot(u, e)))), cover: q.map(u => { const pt = predict(TH, u); return V.map(v => covers(pt, v, T)); })};
  let r = rank(score(f, W), V, blocked); if (useModel && any) r = r.filter(({i}) => V[i].gentle);
  return {any, kw: kw.length > 0, v: V[r[0].i]};
}
const cov = (c, v) => c.items.filter(i => i.themes.some(k => (v.themes[k] ?? 0) >= 2)).length, out = [];
let tp = 0, k = 0, fp = 0; for (const c of hard) { const o = await recommend(c, true), old = await recommend(c, false); if (c.hard) { tp += o.any; k += o.kw; } else fp += o.any;
  out.push({id: c.id, situation: c.situation, items: c.items.map(i => i.text), detected: o.any, before: `${old.v.ref} ${old.v.text}`, after: `${o.v.ref} ${o.v.text}`}); }
const nh = hard.filter(c => c.hard).length; console.log(`힘든 묶음 감지: 단어만 ${k}/${nh}, 단어+분류기 ${tp}/${nh}, 괜찮은 묶음 오탐 ${fp}/${hard.length - nh}`);
for (const s of ['test']) { let a = 0, two = 0, one = 0, n = 0; for (const c of general.filter(c => c.split === s)) { const o = await recommend(c, true); n++; a += o.any && c.kind !== 'hard'; two += cov(c, o.v) >= 2; one += cov(c, o.v) >= 1; } console.log(`일반 test: 1개↑ ${one}/${n} 2개↑ ${two}/${n}, 일반 묶음 중 안전 모드 진입 ${a}`); }
fs.writeFileSync(path.join(ROOT, `tool/.out/hard_${which}.json`), JSON.stringify(out, null, 1));
