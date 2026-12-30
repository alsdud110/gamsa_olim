// eg2: 실험용 ONNX / lite: 앱에 들어가는 LiteRT 모델(device_embed.dart 로 미리 계산한 값만 읽는다). 앱으로 내보낼 때는 반드시 lite
// 임베딩 + 디스크 캐시(tool/.out/). 같은 문장은 다시 계산하지 않는다
import fs from 'node:fs';
import path from 'node:path';
import {pipeline} from '@huggingface/transformers';
import {ROOT} from './common.mjs';
export async function embedder(which) {
  const e5 = which === 'e5', file = path.join(ROOT, `tool/.out/emb_${which}.json`);
  const cache = new Map(fs.existsSync(file) ? Object.entries(JSON.parse(fs.readFileSync(file, 'utf8'))) : []);
  let ex;
  const run = async (texts, prefix) => {
    const keys = texts.map(t => prefix + t), miss = [...new Set(keys.filter(k => !cache.has(k)))];
    if (miss.length && which === 'lite') {
      fs.writeFileSync(path.join(ROOT, 'tool/.out/missing_keys.json'), JSON.stringify(miss));
      throw new Error(`앱 모델 임베딩이 없는 문장 ${miss.length}개. tool/.out/missing_keys.json 을 device_embed.dart 로 계산해 emb_lite.json 에 합칠 것`);
    }
    if (miss.length) {
      ex ??= await pipeline('feature-extraction', e5 ? 'Xenova/multilingual-e5-small' : 'onnx-community/embeddinggemma-2-ONNX',
        {dtype: e5 ? 'q8' : 'q4', session_options: {intraOpNumThreads: 6}});
      for (let i = 0; i < miss.length; i += 16) {
        const b = miss.slice(i, i + 16), o = (await ex(b, {pooling: 'mean', normalize: true})).tolist();
        b.forEach((k, j) => cache.set(k, o[j].map(x => +x.toFixed(5))));
      }
      fs.mkdirSync(path.dirname(file), {recursive: true});
      fs.writeFileSync(file, JSON.stringify(Object.fromEntries(cache)));
    }
    return keys.map(k => cache.get(k));
  };
  return {classify: t => run(t, e5 ? 'query: ' : 'task: classification | query: '), query: t => run(t, e5 ? 'query: ' : 'task: search result | query: '), doc: t => run(t, e5 ? 'passage: ' : 'title: none | text: ')};
}
