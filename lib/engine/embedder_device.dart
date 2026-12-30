import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';

import 'embedder.dart';
import 'engine.dart';

const _asset = 'assets/model/embeddinggemma-2-text-270m.litertlm';

/// 휴대폰 안에서 도는 EmbeddingGemma 2 (텍스트 전용)
Future<Embedder> createEmbedder() async {
  await FlutterEdgeAi.initialize(embeddingBackends: const [LiteRtEmbeddingBackend()]);
  await FlutterEdgeAi.installEmbedder().modelFromAsset(_asset).install();
  return _DeviceEmbedder(await FlutterEdgeAi.getActiveEmbedder(preferredBackend: PreferredBackend.cpu));
}

class _DeviceEmbedder implements Embedder {
  _DeviceEmbedder(this._model);
  final EmbeddingModel _model;

  Future<List<Float32List>> _run(List<String> texts, TaskType task) async {
    final out = await _model.embedAll([for (final t in texts) EmbeddingInput.text(t)], taskType: task);
    return [for (final v in out) _unit(v)];
  }

  static Float32List _unit(List<double> v) {
    final n = math.sqrt(v.fold(0.0, (a, x) => a + x * x));
    return Float32List.fromList([for (final x in v) x / n]);
  }

  @override
  Future<Embeddings> embed(List<String> texts) async {
    final q = await _run([...texts, texts.join('. ')], TaskType.retrievalQuery);
    final c = await _run(texts, TaskType.classification);
    return Embeddings(query: q.sublist(0, 3), classify: c, joint: q[3]);
  }
}
