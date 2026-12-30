import 'embedder.dart';

/// 모델을 돌릴 수 없는 환경(웹 미리보기)
Future<Embedder> createEmbedder() async => throw UnsupportedError('이 환경에서는 모델을 쓸 수 없음');
