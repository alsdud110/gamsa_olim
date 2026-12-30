// tool/device_embed.dart 의 맥 버전: iOS 시뮬레이터에서 앱과 같은 모델(LiteRT)로 임베딩을 만든다. 윈도우 값과 코사인 0.998 이상으로 같다.
//   flutter test integration_test/embed_keys_test.dart -d <시뮬레이터> \
//     --dart-define=KEYS=$PWD/tool/.out/missing_keys.json --dart-define=OUT=$PWD/tool/.out/new_lite.jsonl
// 결과 줄([문장, 벡터])을 tool/.out/emb_lite.json 에 합친다.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('문장 임베딩 만들기', (t) async {
    await t.runAsync(() async {
      final keys = (jsonDecode(File(const String.fromEnvironment('KEYS')).readAsStringSync()) as List).cast<String>();
      final out = File(const String.fromEnvironment('OUT')).openWrite();
      await FlutterEdgeAi.initialize(embeddingBackends: const [LiteRtEmbeddingBackend()]);
      await FlutterEdgeAi.installEmbedder().modelFromAsset('assets/model/embeddinggemma-2-text-270m.litertlm').install();
      final m = await FlutterEdgeAi.getActiveEmbedder(preferredBackend: PreferredBackend.cpu);
      for (var i = 0; i < keys.length; i += 32) {
        final b = keys.sublist(i, math.min(i + 32, keys.length));
        final vs = await m.embedAll([for (final k in b) EmbeddingInput.text(k)], taskType: TaskType.none);
        for (var j = 0; j < b.length; j++) {
          final n = math.sqrt(vs[j].fold(0.0, (a, x) => a + x * x));
          out.writeln(jsonEncode([b[j], [for (final x in vs[j]) double.parse((x / n).toStringAsFixed(6))]]));
        }
      }
      await out.close();
      expect(keys, isNotEmpty);
    });
  }, timeout: Timeout.none);
}
