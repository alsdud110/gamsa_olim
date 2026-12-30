// 평가 문장 임베딩을 미리 캐시에 넣는다 (평가를 동시에 돌리기 전에 실행)
import {readJson, readLines} from './common.mjs';
import {embedder} from './embed.mjs';
const E = await embedder(process.argv[2] ?? 'eg2'), cs = ['gratitudes', 'hard', 'hard2'].flatMap(f => readLines(`data/eval/${f}.jsonl`)), t = cs.flatMap(c => c.items.map(i => i.text));
await E.classify(t); await E.query(t); await E.query(cs.map(c => c.items.map(i => i.text).join('. ')));
const V = readJson('assets/verses.json').verses; await E.doc(V.map(v => v.text)); await E.doc(V.flatMap(v => v.situations));
