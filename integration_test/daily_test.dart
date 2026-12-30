// 일상 감사 세 가지 묶음을 실제 앱 엔진(기기 모델 포함)에 넣고, 고른 말씀이 감사 주제에 닿는지 잰다.
// iOS 시뮬레이터 전용(맥의 파일을 바로 읽고 쓴다):
//   flutter test integration_test/daily_test.dart -d <시뮬레이터> \
//     --dart-define=DAILY=$PWD/data/eval/daily.jsonl --dart-define=OUT=$PWD/tool/.out/daily.txt
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gamsa_olim/app_state.dart';
import 'package:gamsa_olim/engine/engine.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('일상 감사 묶음 추천 평가', (t) async {
    await t.runAsync(() async {
      final cases = [for (final l in File(const String.fromEnvironment('DAILY')).readAsLinesSync()) if (l.trim().isNotEmpty) jsonDecode(l) as Map<String, dynamic>];
      final state = await AppState.load();
      // 감사 하나가 말씀의 주제(2점 이상)와 하나라도 겹치면 닿은 것으로 센다. data/eval 평가와 같은 기준
      int cov(List items, Verse v) => items.where((i) => (i['themes'] as List).any((k) => (v.themes[k] ?? 0) >= 2)).length;
      final out = <String>[], levels = <Level, int>{}, freq = <String, int>{};
      var one = 0, two = 0, three = 0, best = 0, sum = 0, unmatched = 0;
      final sw = Stopwatch()..start();
      for (final c in cases) {
        final items = c['items'] as List, texts = [for (final i in items) i['text'] as String];
        final f = await state.find(texts), v = f.ranking.first, k = cov(items, v);
        final most = state.engine.verses.map((x) => cov(items, x)).reduce((a, b) => a > b ? a : b);
        levels[f.level] = (levels[f.level] ?? 0) + 1;
        freq[v.ref] = (freq[v.ref] ?? 0) + 1;
        if (!f.matched) unmatched++;
        one += k >= 1 ? 1 : 0;
        two += k >= 2 ? 1 : 0;
        three += k == 3 ? 1 : 0;
        best += k == most ? 1 : 0;
        sum += k;
        out.add('${c['id']} [$k/$most] ${f.level.name} ${texts.join(' | ')}  (${[for (final i in items) (i['themes'] as List).join('+')].join(' / ')})\n    => ${v.ref} ${v.text}  {${v.themes.entries.where((e) => e.value >= 2).map((e) => e.key).join(',')}}');
      }
      final n = cases.length, top = freq.entries.toList()..sort((a, b) => b.value - a.value);
      final summary = [
        '묶음 $n개  걸린 시간 ${(sw.elapsedMilliseconds / 1000).toStringAsFixed(1)}초  모델 못 씀 $unmatched',
        '감사 1개 이상 닿음 $one/$n  2개 이상 $two/$n  3개 모두 $three/$n  평균 ${(sum / n).toStringAsFixed(2)}개',
        '닿을 수 있는 최대만큼 닿음 $best/$n',
        '단계 ${levels.entries.map((e) => '${e.key.name} ${e.value}').join(', ')}',
        '서로 다른 구절 ${freq.length}개  가장 많이 나온 것 ${top.take(8).map((e) => '${e.key}×${e.value}').join(' ')}',
      ];
      File(const String.fromEnvironment('OUT')).writeAsStringSync([...summary, '', ...out].join('\n'));
      for (final s in summary) {
        print('DAILY $s'); // ignore: avoid_print
      }
      expect(unmatched, 0, reason: '모델이 돌지 않았다');
    });
  }, timeout: Timeout.none);
}
