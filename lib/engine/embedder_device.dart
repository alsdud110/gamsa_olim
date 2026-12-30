import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';
import 'package:large_file_handler/large_file_handler.dart';
import 'package:path_provider/path_provider.dart';

import 'crash_guard.dart';
import 'embedder.dart';
import 'engine.dart';

const _name = 'embeddinggemma-2-text-270m.litertlm';

/// 휴대폰 안에서 도는 EmbeddingGemma 2 (텍스트 전용)
Future<Embedder> createEmbedder() async {
  await _refuseTranslated();
  await FlutterEdgeAi.initialize(embeddingBackends: const [LiteRtEmbeddingBackend()]);
  final builder = FlutterEdgeAi.installEmbedder();
  await (Platform.isAndroid ? builder.modelFromFile(await _unpack()) : builder.modelFromAsset('assets/model/$_name')).install();
  final dir = (await getApplicationSupportDirectory()).path;
  final model = await CrashGuard(File('$dir/model_open')).run(() => FlutterEdgeAi.getActiveEmbedder(preferredBackend: PreferredBackend.cpu));
  return _DeviceEmbedder(model, CrashGuard(File('$dir/model_run')));
}

/// x86 기기(PC 에뮬레이터, 일부 크롬북)는 arm64 앱을 변환해 돌리는데, 거기서 모델을 열면 앱이 꺼진다.
Future<void> _refuseTranslated() async {
  if (!Platform.isAndroid) return;
  final abi = '${(await Process.run('getprop', ['ro.product.cpu.abi'])).stdout}'.trim();
  if (abi.startsWith('x86')) throw UnsupportedError('모델은 arm64 기기에서만 돈다 ($abi)');
}

/// 처음 한 번 모델을 앱 폴더로 꺼낸다.
/// 패키지의 modelFromAsset 은 안드로이드에서 1KB 마다 진행률을 화면 스레드로 보내(약 16만 번) 앱이 멈추므로 직접 복사한다.
Future<String> _unpack() async {
  final target = File('${(await getApplicationSupportDirectory()).path}/$_name');
  if (await target.exists()) return target.path;
  final part = File('${(await getApplicationDocumentsDirectory()).path}/$_name.part');
  await LargeFileHandler().copyAssetToLocalStorage(assetName: 'model/$_name', targetPath: '$_name.part');
  await target.parent.create(recursive: true);
  await part.rename(target.path); // 다 꺼낸 뒤에만 제 이름을 준다
  return target.path;
}

class _DeviceEmbedder implements Embedder {
  _DeviceEmbedder(this._model, this._guard);
  final EmbeddingModel _model;
  final CrashGuard _guard;

  Future<List<Float32List>> _run(List<String> texts, TaskType task) async {
    final out = await _model.embedAll([for (final t in texts) EmbeddingInput.text(t)], taskType: task);
    return [for (final v in out) _unit(v)];
  }

  static Float32List _unit(List<double> v) {
    final n = math.sqrt(v.fold(0.0, (a, x) => a + x * x));
    return Float32List.fromList([for (final x in v) x / n]);
  }

  @override
  Future<Embeddings> embed(List<String> texts) => _guard.run(() => _embed(texts));

  Future<Embeddings> _embed(List<String> texts) async {
    final q = await _run([...texts, texts.join('. ')], TaskType.retrievalQuery);
    final c = await _run(texts, TaskType.classification);
    return Embeddings(query: q.sublist(0, 3), classify: c, joint: q[3]);
  }
}
