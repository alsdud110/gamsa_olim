import 'engine.dart';

export 'embedder_none.dart' if (dart.library.ffi) 'embedder_device.dart' show createEmbedder;

/// 감사 문장을 숫자 벡터로 바꾸는 모델. 모델을 바꾸면 엔진 파일도 다시 내보내야 한다.
abstract interface class Embedder {
  Future<Embeddings> embed(List<String> texts);
}
