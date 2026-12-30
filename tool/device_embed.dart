// 앱과 같은 모델(LiteRT)로 학습·평가 문장의 임베딩을 만든다. 실험용 ONNX 모델과 값이 달라 섞어 쓸 수 없다.
// 윈도우용 사본의 lib/ 에 넣고 `flutter build windows -t lib/device_embed.dart` 로 빌드해 돌린다.
//   GAMSA_KEYS=지시문까지 붙은 문장 목록(JSON 배열)  GAMSA_OUT=결과 파일  GAMSA_SHARD=0/4
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final env = Platform.environment, out = File(env['GAMSA_OUT']!).openWrite();
  try {
    final keys = (jsonDecode(File(env['GAMSA_KEYS']!).readAsStringSync()) as List).cast<String>();
    final shard = env['GAMSA_SHARD']!.split('/').map(int.parse).toList();
    await FlutterEdgeAi.initialize(embeddingBackends: const [LiteRtEmbeddingBackend()]);
    await FlutterEdgeAi.installEmbedder().modelFromAsset('assets/model/embeddinggemma-2-text-270m.litertlm').install();
    final m = await FlutterEdgeAi.getActiveEmbedder(preferredBackend: PreferredBackend.cpu);
    for (var i = shard[0]; i < keys.length; i += shard[1]) {
      final v = await m.embed(EmbeddingInput.text(keys[i]), taskType: TaskType.none);
      final n = math.sqrt(v.fold(0.0, (a, x) => a + x * x));
      out.writeln(jsonEncode([keys[i], [for (final x in v) double.parse((x / n).toStringAsFixed(6))]]));
    }
    out.writeln('"끝"');
  } catch (e) {
    out.writeln(jsonEncode({'error': '$e'}));
  }
  await out.close();
  exit(0);
}
