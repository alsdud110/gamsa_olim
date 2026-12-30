// 임베딩 위에 얹는 주제 분류기: 주제마다 로지스틱 회귀 하나 (전체 배치 Adam, 결정적)
export function train(X, Y, {l2 = 1e-3, epochs = 120, lr = 0.05} = {}) {
  const n = X.length, d = X[0].length, k = Y[0].length;
  const mean = Array(d).fill(0), sd = Array(d).fill(0);
  for (const x of X) for (let j = 0; j < d; j++) mean[j] += x[j] / n;
  for (const x of X) for (let j = 0; j < d; j++) sd[j] += (x[j] - mean[j]) ** 2 / n;
  for (let j = 0; j < d; j++) sd[j] = Math.sqrt(sd[j]) || 1;
  const D = d + 1, Z = X.map(x => { const z = new Float64Array(D); for (let j = 0; j < d; j++) z[j] = (x[j] - mean[j]) / sd[j] / Math.sqrt(d); z[d] = 1; return z; });
  const W = Array.from({length: k}, () => new Float64Array(D)), M = W.map(() => new Float64Array(D)), S = W.map(() => new Float64Array(D));
  for (let e = 1; e <= epochs; e++) for (let c = 0; c < k; c++) {
    const g = new Float64Array(D), w = W[c];
    for (let i = 0; i < n; i++) { let s = 0; const z = Z[i]; for (let j = 0; j < D; j++) s += w[j] * z[j];
      const r = (1 / (1 + Math.exp(-s)) - Y[i][c]) / n; for (let j = 0; j < D; j++) g[j] += r * z[j]; }
    for (let j = 0; j < D; j++) { const gj = g[j] + (j < d ? l2 * w[j] : 0); M[c][j] = .9 * M[c][j] + .1 * gj; S[c][j] = .999 * S[c][j] + .001 * gj * gj;
      w[j] -= lr * 10 * (M[c][j] / (1 - .9 ** e)) / (Math.sqrt(S[c][j] / (1 - .999 ** e)) + 1e-8); }
  }
  // 정규화를 가중치에 접어 넣어 기기에서는 내적 한 번으로 끝낸다
  return W.map(w => { let b = w[d]; const v = []; for (let j = 0; j < d; j++) { const a = w[j] / sd[j] / Math.sqrt(d); v.push(a); b -= a * mean[j]; } return {v, b}; });
}
export const predict = (H, x) => H.map(({v, b}) => { let s = b; for (let j = 0; j < x.length; j++) s += v[j] * x[j]; return 1 / (1 + Math.exp(-s)); });
