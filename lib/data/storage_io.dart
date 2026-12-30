import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<File> _file() async => File('${(await getApplicationDocumentsDirectory()).path}/journal.json');

Future<String?> readJournal() async {
  final f = await _file();
  return await f.exists() ? f.readAsString() : null;
}

/// 쓰다가 꺼져도 원본이 남도록 옆에 쓰고 바꿔치기한다.
Future<void> writeJournal(String s) async {
  final f = await _file(), tmp = File('${f.path}.tmp');
  await tmp.writeAsString(s, flush: true);
  await tmp.rename(f.path);
}

/// 읽을 수 없는 기록은 지우지 않고 따로 남긴다.
Future<void> setAsideJournal() async {
  final f = await _file();
  if (await f.exists()) await f.rename('${f.path}.broken-${DateTime.now().millisecondsSinceEpoch}');
}
