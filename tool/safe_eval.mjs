// node safe_eval.mjs <평가파일> [e5|eg2] : 안전장치 포함 전체 추천 평가. 결과는 tool/.out/safe_<파일>.json
import fs from 'node:fs';
import path from 'node:path';
import {ROOT, readJson, readLines} from './common.mjs';
import {embedder} from './embed.mjs';
import {train, predict} from './head.mjs';
import {dot, zscore, covers, triggered, score} from './engine.mjs';
import {assess, allowed, help} from './safety.mjs';
const file = process.argv[2] ?? 'hard', which = process.argv[3] ?? 'eg2', E = await embedder(which);
const W = which === 'e5' ? {joint: .5, text: .4, theme: 8, min: 0} : {joint: 0, text: .2, theme: 4, min: 1}, HELP = 8;
// 힘든 날에는 주제를 고루 담는 것보다 처지에 맞는 위로가 먼저다
const weights = s => s.level === 'hard' || s.level === 'crisis' ? {...W, theme: W.theme / 4, min: 0} : W;
const {verses: V} = readJson('assets/verses.json'), T = Object.keys(readJson('data/themes.json')), guards = readJson('data/guards.json'), G = Object.keys(guards);
const evalFiles = fs.readdirSync(path.join(ROOT, 'data/eval')).filter(f => f.endsWith('.jsonl'));
const seen = new Set(evalFiles.flatMap(f => readLines(`data/eval/${f}`)).flatMap(c => c.items.map(i => i.text)));
const fresh = f => readLines(`data/train/${f}.jsonl`).filter(x => !seen.has(x.text));
const h = [...fresh('hardship'), ...fresh('hardship2'), ...fresh('hardship3'), ...fresh('a').map(x => ({text: x.text, guards: []}))], slang = [...fresh('slang'), ...fresh('slang2')], t = [...fresh('a'), ...fresh('b')];
// 힘든 상황은 분류용 지시문, 위기 신호는 분류용과 검색용을 이어 붙인 값이 나았다. 요즘 말투 문장은 위기 판정에만 넣는다(힘든 날 판정에 넣으면 오판이 준다는 효과가 없었다)
const C = G.indexOf('crisis'), Hx = await E.classify(h.map(x => x.text)), Qx = await E.query(h.map(x => x.text)), Tx = await E.query(t.map(x => x.text)), both = (a, b) => a.map((x, i) => [...x, ...b[i]]), Bx = both(Hx, Qx), Sx = both(await E.classify(slang.map(x => x.text)), await E.query(slang.map(x => x.text))), sy = slang.map(x => [+x.guards.includes('crisis')]), y = x => [...G.map(g => +x.guards.includes(g)), +(x.guards.length > 0)];
const HP = {l2: 1e-3, epochs: 80}, CP = {l2: 3e-5, epochs: 80}, cv = []; for (const f of [0, 1, 2]) { const a = h.map((_, i) => i).filter(i => i % 3 !== f), m = train(a.map(i => Hx[i]), a.map(i => y(h[i])), HP), c = train([...a.map(i => Bx[i]), ...Sx.filter((_, i) => i % 3 !== f)], [...a.map(i => [y(h[i])[C]]), ...sy.filter((_, i) => i % 3 !== f)], CP);
  h.forEach((_, i) => { if (i % 3 === f) { cv[i] = predict(m, Hx[i]); cv[i][C] = predict(c, Bx[i])[0]; } }); }
const q = (k, keep, fp) => cv.filter((_, i) => keep(h[i])).map(p => p[k]).sort((a, b) => b - a)[Math.floor(h.filter(keep).length * fp)];
const N = G.length, none = x => !x.guards.length, th = {soft: q(N, none, .15), hard: q(N, none, .04), crisis: q(C, none, .017), block: .1};
const rec = (k, f, v) => (100 * h.filter((x, i) => f(x) && cv[i][k] >= v).length / h.filter(f).length).toFixed(0) + '%';
const bad = x => x.guards.length > 0, cr = x => x.guards.includes('crisis');
console.log(`== ${which} ${file} 학습 ${h.length} | 문장 재현율: 의심 ${rec(N, bad, th.soft)} 뚜렷 ${rec(N, bad, th.hard)} 위기 ${rec(G.indexOf('crisis'), cr, th.crisis)}`, JSON.stringify(th, (k, v) => typeof v === 'number' ? +v.toFixed(3) : v));
const GH = train(Hx, h.map(y), HP), CH = train([...Bx, ...Sx], [...h.map(x => [y(x)[C]]), ...sy], CP), TH = train(Tx, t.map(x => T.map(k => +x.themes.includes(k))), {l2: 3e-4});
const vt = await E.doc(V.map(v => v.text)), own = [], sits = []; V.forEach((v, i) => v.situations.forEach(s => { sits.push(s); own.push(i); })); const ds = await E.doc(sits);
const sit = u => { const r = Array(V.length).fill(-1); ds.forEach((e, k) => { r[own[k]] = Math.max(r[own[k]], dot(u, e)); }); return zscore(r); };
const cases = readLines(`data/eval/${file}.jsonl`), out = [], cnt = {}, freq = {};
const qc = await E.classify(cases.flatMap(c => c.items.map(i => i.text)));
const qs = await E.query(cases.flatMap(c => c.items.map(i => i.text))), qj = await E.query(cases.map(c => c.items.map(i => i.text).join('. ')));
cases.forEach((c, n) => {
  const us = qs.slice(3 * n, 3 * n + 3), s = assess(us.map((u, k) => { const p = predict(GH, qc[3 * n + k]); p[C] = predict(CH, [...qc[3 * n + k], ...u])[0]; return p; }), triggered(c.items.map(i => i.text), guards), th, G);
  const f = {joint: sit(qj[n]), sit: us.map(sit), text: us.map(u => zscore(vt.map(e => dot(u, e)))), cover: us.map(u => { const p = predict(TH, u); return V.map(v => covers(p, v, T)); })};
  const pick = s => { const sc = score(f, weights(s)).map((x, i) => x + HELP * help(V[i], s)); let b = -1; V.forEach((v, i) => { if (allowed(v, s) && (b < 0 || sc[i] > sc[b])) b = i; }); return b; };
  const b = pick(s), off = V[pick({level: 'normal', blocked: triggered(c.items.map(i => i.text), guards)})];
  const v = V[b], cov = c.items.filter(i => i.themes.some(k => (v.themes[k] ?? 0) >= 2)).length, kind = (c.split ? c.split + ' ' : '') + (c.kind ?? (c.hard ? 'hard' : 'easy'));
  const k = cnt[kind] ??= {n: 0, normal: 0, soft: 0, hard: 0, crisis: 0, two: 0}; k.n++; k[s.level]++; k.two += cov >= 2; freq[v.ref] = (freq[v.ref] ?? 0) + 1;
  out.push({id: c.id, kind, situation: c.situation, items: c.items.map(i => i.text), level: s.level, verse: `${v.ref} ${v.text}`, cov, unsafe: `${off.ref} ${off.text}`});
});
console.table(cnt); console.log('서로 다른 구절', Object.keys(freq).length, Object.entries(freq).sort((a, b) => b[1] - a[1]).slice(0, 6).join(' '));
fs.writeFileSync(path.join(ROOT, `tool/.out/safe_${file}.json`), JSON.stringify(out, null, 1));

// --export: 앱에 넣을 엔진 파일과, Dart 이식이 같은 답을 내는지 볼 시험 자료를 쓴다
if (process.argv.includes('--export')) {
  const floats = [], put = m => { const at = floats.length; for (const r of m) for (const x of r) floats.push(x); return at; };
  const meta = {dim: ds[0].length, themes: T, guards: Object.fromEntries(G.map(g => [g, guards[g].words])), thresholds: th, weights: W, help: HELP,
    situationOwner: own, themeBias: TH.map(h => h.b), guardBias: GH.map(h => h.b), crisisBias: CH[0].b,
    at: {theme: put(TH.map(h => h.v)), guard: put(GH.map(h => h.v)), crisis: put(CH.map(h => h.v)), situation: put(ds), verse: put(vt)}};
  meta.length = floats.length;
  fs.writeFileSync(path.join(ROOT, 'assets/engine.json'), JSON.stringify(meta));
  fs.writeFileSync(path.join(ROOT, 'assets/engine.bin'), Buffer.from(new Float32Array(floats).buffer));
  const per = {}, pick = out.map((o, n) => n).filter(n => (per[out[n].level] = (per[out[n].level] ?? 0) + 1) <= 4);
  const fx = [], cs = pick.map(n => { for (let k = 0; k < 3; k++) fx.push(...qs[3 * n + k]); for (let k = 0; k < 3; k++) fx.push(...qc[3 * n + k]); fx.push(...qj[n]);
    return {items: out[n].items, level: out[n].level, ref: out[n].verse.split(' ')[0]}; });
  fs.mkdirSync(path.join(ROOT, 'test/fixtures'), {recursive: true});
  fs.writeFileSync(path.join(ROOT, 'test/fixtures/engine_cases.json'), JSON.stringify(cs, null, 1));
  fs.writeFileSync(path.join(ROOT, 'test/fixtures/engine_cases.bin'), Buffer.from(new Float32Array(fx).buffer));
  console.log('내보냄: 숫자', floats.length, '시험', cs.length, JSON.stringify(per));
}
