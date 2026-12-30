import 'dart:io';

/// 모델 엔진이 네이티브에서 죽으면 앱이 오류를 잡지 못하고 통째로 꺼진다.
/// 시작할 때 표시를 남기고 끝나면 지운다. 표시가 [limit]번 남아 있으면 [rest] 동안 시도하지 않고 오류를 던진다.
class CrashGuard {
  CrashGuard(this.file, {this.limit = 2, this.rest = const Duration(days: 7)});

  final File file;
  final int limit;
  final Duration rest;

  Future<T> run<T>(Future<T> Function() action) async {
    var count = 0;
    if (await file.exists()) {
      count = (await file.readAsString()).length;
      if (count >= limit) {
        if (DateTime.now().difference(await file.lastModified()) < rest) {
          throw StateError('모델이 $count번 앱을 꺼뜨려 잠시 쓰지 않음');
        }
        count = 0;
      }
    }
    await file.parent.create(recursive: true);
    await file.writeAsString('x' * (count + 1), flush: true);
    try {
      return await action();
    } finally {
      if (await file.exists()) await file.delete(); // 잡을 수 있는 오류는 꺼진 것이 아니다
    }
  }
}
