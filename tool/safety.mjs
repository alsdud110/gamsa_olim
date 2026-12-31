// 안전장치. 나중에 Dart로 그대로 옮길 기준 구현.
// normal: 평소 / soft: 조금 의심됨 → 누구에게나 무난한 구절만 / hard: 힘든 날 → 위로 구절만 / crisis: 위기 → 위로 구절 + 상담 안내
export function assess(probs, keywords, th, G) {
  const p = G.map((_, k) => Math.max(...probs.map(x => x[k]))), any = Math.max(...probs.map(x => x[G.length]));
  const at = k => p[G.indexOf(k)];
  let level = 'normal';
  if (any >= th.soft || keywords.length) level = 'soft';
  if (any >= th.hard || (keywords.length && any >= th.soft)) level = 'hard';
  // 위기 점수만으로도 위기로 본다. '힘든 날' 점수까지 요구했더니 돌려 말한 위기를 놓쳤다
  if (keywords.includes('crisis') || at('crisis') >= th.crisis) level = 'crisis';
  const blocked = G.filter((g, k) => keywords.includes(g) || (level !== 'normal' && p[k] >= th.block));
  // 확실할 때만 무거운 구절(애통, 눈물)까지 쓴다. 애매하면 같은 위로라도 부드러운 구절을 쓴다
  return {level, blocked, sure: any >= th.sure, p: Object.fromEntries(G.map((g, k) => [g, p[k]]))};
}
export function allowed(v, s) {
  if (v.avoid.some(x => s.blocked.includes(x))) return false;
  if (s.level === 'crisis') return v.helps.includes('crisis');
  if (s.level === 'hard') return v.gentle && (s.sure || !v.somber);
  if (s.level === 'soft') return !v.somber && v.gentle;
  return !v.somber;
}
/** 처지에 특히 어울리는 구절에 주는 가산점 */
export const help = (v, s) => s.level === 'hard' || s.level === 'crisis' ? Math.max(0, ...v.helps.map(g => s.p[g])) : 0;
