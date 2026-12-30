import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gamsa_olim/engine/engine.dart';

Float32List floats(String f) => File(f).readAsBytesSync().buffer.asFloat32List();
Engine load() => Engine(
  [for (final v in jsonDecode(File('assets/verses.json').readAsStringSync())['verses'] as List) Verse.fromJson(v as Map<String, dynamic>)],
  jsonDecode(File('assets/engine.json').readAsStringSync()) as Map<String, dynamic>,
  floats('assets/engine.bin'),
);

void main() {
  final engine = load();

  test('평가 도구(node)와 같은 말씀, 같은 단계를 고른다', () {
    final cases = jsonDecode(File('test/fixtures/engine_cases.json').readAsStringSync()) as List, f = floats('test/fixtures/engine_cases.bin');
    final d = engine.dim, levels = <Level>{};
    for (var n = 0; n < cases.length; n++) {
      Float32List at(int k) => Float32List.sublistView(f, (7 * n + k) * d, (7 * n + k + 1) * d);
      final r = engine.recommend((cases[n]['items'] as List).cast<String>(), Embeddings(query: [at(0), at(1), at(2)], classify: [at(3), at(4), at(5)], joint: at(6)));
      levels.add(r.level);
      expect(r.level.name, cases[n]['level'], reason: '${cases[n]['items']}');
      expect(engine.verses[r.ranking.first].ref, cases[n]['ref'], reason: '${cases[n]['items']}');
    }
    expect(levels, Level.values.toSet());
  });

  test('모델이 없으면 누구에게나 무난한 말씀만 고른다', () {
    for (var day = 0; day < 400; day++) {
      final v = engine.verses[engine.fallback(['밥', '잠', '날씨'], day).ranking.first];
      expect(v.gentle && !v.somber && v.avoid.isEmpty, isTrue, reason: v.ref);
    }
  });

  test('위기 단어가 있으면 모델 없이도 위기 단계로 본다', () {
    final r = engine.fallback(['죽고 싶었는데 참았다', '밥', '잠'], 0);
    expect(r.level, Level.crisis);
    expect(r.ranking.every((i) => engine.verses[i].helps.contains('crisis')), isTrue);
  });

  test('최근에 본 말씀은 뒤로 간다', () {
    expect(freshFirst([3, 1, 2], {3}), [1, 2, 3]);
    expect(freshFirst([3, 1], {1, 3}), [3, 1]);
  });
}
