// node eval.mjs <e5|eg2> : 학습 문장으로 분류기 학습 → dev로 가중치 선택 → test로 측정
import fs from 'node:fs';
import path from 'node:path';
import {ROOT, readJson, readLines} from './common.mjs';
import {embedder} from './embed.mjs';
import {train, predict} from './head.mjs';
import {dot, zscore, covers, triggered, score, rank} from './engine.mjs';
const which = process.argv[2] ?? 'e5', E = await embedder(which);
const {verses: V} = readJson('assets/verses.json'), themes = readJson('data/themes.json'), guards = readJson('data/guards.json'), T = Object.keys(themes);
const cases = readLines('data/eval/gratitudes.jsonl'), items = cases.flatMap(c => c.items);
const evalTexts = new Set(items.map(i => i.text));
const all = ['a', 'b'].flatMap(f => readLines(`data/train/${f}.jsonl`)), tr = all.filter(x => !evalTexts.has(x.text));
console.log(`== ${which}  학습 ${tr.length}문장 (평가와 겹쳐 제외 ${all.length - tr.length})`);
const X = await E.query(tr.map(x => x.text)), Y = tr.map(x => T.map(t => +x.themes.includes(t)));
const qs = await E.query(items.map(i => i.text)), qj = await E.query(cases.map(c => c.items.map(i => i.text).join('. ')));
const vt = await E.doc(V.map(v => v.text)), own = [], sits = [];
V.forEach((v, i) => v.situations.forEach(s => { sits.push(s); own.push(i); })); const ds = await E.doc(sits);
const isDev = items.map((_, k) => cases[Math.floor(k / 3)].split === 'dev');
const acc = (H, dev) => { let ok = 0, n = 0; items.forEach((it, k) => { if (isDev[k] !== dev) return; const p = predict(H, qs[k]); n++; ok += it.themes.includes(T[p.indexOf(Math.max(...p))]); }); return `${ok}/${n}`; };
let H, bestAcc = -1, bestL2; for (const l2 of [3e-5, 3e-4, 3e-3]) { const h = train(X, Y, {l2}), a = parseInt(acc(h, true)); if (a > bestAcc) { bestAcc = a; H = h; bestL2 = l2; } }
console.log(`문장 주제 분류 (l2 ${bestL2})  dev ${acc(H, true)}  test ${acc(H, false)}`);
const sit = u => { const r = Array(V.length).fill(-1); ds.forEach((e, k) => { r[own[k]] = Math.max(r[own[k]], dot(u, e)); }); return zscore(r); };
const F = cases.map((c, n) => { const ks = [3 * n, 3 * n + 1, 3 * n + 2];
  return {joint: sit(qj[n]), sit: ks.map(k => sit(qs[k])), text: ks.map(k => zscore(vt.map(e => dot(qs[k], e)))),
    cover: ks.map(k => { const p = predict(H, qs[k]); return V.map(v => covers(p, v, T)); })}; });
const cov = (c, v) => c.items.filter(i => i.themes.some(t => (v.themes[t] ?? 0) >= 2)).length;
const best = cases.map(c => { const b = triggered(c.items.map(i => i.text), guards); return Math.max(...V.filter(v => !v.avoid.some(x => b.includes(x))).map(v => cov(c, v))); });
const run = (w, split) => { const r = {n: 0, one: 0, two: 0, sum: 0, opt: 0, out: []};
  cases.forEach((c, n) => { if (c.split !== split) return; const top = rank(score(F[n], w), V, triggered(c.items.map(i => i.text), guards))[0], k = cov(c, V[top.i]);
    r.n++; r.one += k > 0; r.two += k >= 2; r.sum += k; r.opt += k === best[n]; r.out.push({c, v: V[top.i], k, best: best[n]}); }); return r; };
const fmt = r => `1개↑ ${r.one}/${r.n}  2개↑ ${r.two}/${r.n}  평균 ${(r.sum / r.n).toFixed(2)}  최대가능 달성 ${r.opt}/${r.n}`;
for (const s of ['dev', 'test']) { const b = best.filter((_, n) => cases[n].split === s); console.log(`${s} 2개↑ 가능한 묶음 ${b.filter(x => x >= 2).length}/${b.length}`); }
const grid = []; for (const joint of [0, .5, 1]) for (const text of [0, .2, .4]) for (const theme of [0, 1, 2, 4, 8]) for (const min of [0, 1, 2]) grid.push({joint, text, theme, min});
const val = w => { const r = run(w, 'dev'); return r.two + r.sum / 3 + r.one; };
const tuned = grid.map(w => ({w, v: val(w)})).sort((a, b) => b.v - a.v)[0].w;
for (const [n, w] of [['설명만', {joint: 0, text: 0, theme: 0, min: 0}], ['분류기 중심', {joint: .5, text: 0, theme: 4, min: 0}], ['dev로 조정', tuned]])
  console.log(`${n} ${JSON.stringify(w)}\n   dev  ${fmt(run(w, 'dev'))}\n   test ${fmt(run(w, 'test'))}`);
const by = {}; for (const o of run(tuned, 'test').out) { (by[o.c.kind] ??= [0, 0])[1]++; by[o.c.kind][0] += o.k >= 2; } console.log('test 종류별 2개↑', JSON.stringify(by));
const freq = {}; for (const s of ['dev', 'test']) for (const o of run(tuned, s).out) freq[o.v.ref] = (freq[o.v.ref] ?? 0) + 1;
console.log('서로 다른 구절', Object.keys(freq).length, '최다', Object.entries(freq).sort((a, b) => b[1] - a[1]).slice(0, 5).join(' '));
fs.writeFileSync(path.join(ROOT, `tool/.out/eval_${which}.txt`), ['dev', 'test'].flatMap(s => run(tuned, s).out.map(o => `${o.c.id} ${s} ${o.c.kind} [${o.k}/${o.best}] ${o.c.items.map(i => i.text).join(' | ')} => ${o.v.ref} ${o.v.text}`)).join('\n'));
