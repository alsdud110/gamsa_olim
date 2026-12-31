// 추천 점수 계산. 나중에 Dart로 그대로 옮길 기준 구현.
export const dot = (a, b) => { let s = 0; for (let i = 0; i < a.length; i++) s += a[i] * b[i]; return s; };
export const zscore = a => {
  const m = a.reduce((x, y) => x + y, 0) / a.length;
  const sd = Math.sqrt(a.reduce((x, y) => x + (y - m) ** 2, 0) / a.length) || 1;
  return a.map(x => (x - m) / sd);
};
/** 문장에 걸리는 회피 상황 키. skip 은 글자만 같은 다른 말(유산균, 송편을 빚었다)이라 먼저 지운다 */
export const triggered = (texts, guards) => Object.keys(guards).filter(g => texts.some(t => {
  const s = (guards[g].skip ?? []).reduce((a, x) => a.replaceAll(x, ' '), t);
  return guards[g].words.some(w => s.includes(w));
}));
/** 구절이 문장의 주제를 담을 확률. 강도 3=1, 2=0.8, 1=0.25 */
const POWER = [0, .25, .8, 1];
export const covers = (probs, verse, keys) => 1 - keys.reduce((p, t, j) => p * (1 - probs[j] * POWER[verse.themes[t] ?? 0]), 1);
/**
 * f: {joint, sit[3], text[3], cover[3]} (모두 구절별 배열), w: 가중치
 * cover 합 = 이 구절이 담을 것으로 기대되는 감사의 수. min은 가장 소홀한 감사를 끌어올린다.
 */
export function score(f, w) {
  return f.joint.map((j, i) => {
    const near = [0, 1, 2].map(k => (1 - w.text) * f.sit[k][i] + w.text * f.text[k][i]), c = f.cover.map(a => a[i]);
    return w.joint * j + (near[0] + near[1] + near[2]) / 3 + w.theme * (c[0] + c[1] + c[2]) + w.min * Math.min(...c);
  });
}
export function rank(scores, verses, blocked) {
  return scores.map((s, i) => ({i, s})).filter(({i}) => !verses[i].avoid.some(x => blocked.includes(x))).sort((a, b) => b.s - a.s);
}
