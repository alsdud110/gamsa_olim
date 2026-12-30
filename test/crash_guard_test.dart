import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gamsa_olim/engine/crash_guard.dart';

void main() {
  late Directory dir;
  late File mark;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('guard');
    mark = File('${dir.path}/open');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('잘 끝나거나 오류를 던지면 표시가 남지 않는다', () async {
    expect(await CrashGuard(mark).run(() async => 7), 7);
    expect(mark.existsSync(), isFalse);
    await expectLater(CrashGuard(mark).run(() async => throw 'x'), throwsA('x'));
    expect(mark.existsSync(), isFalse);
  });

  test('두 번 꺼지면 더 시도하지 않고, 쉬는 기간이 지나면 다시 해 본다', () async {
    mark.writeAsStringSync('x'); // 한 번 꺼진 흔적
    expect(await CrashGuard(mark).run(() async => mark.readAsStringSync()), 'xx');

    mark.writeAsStringSync('xx');
    var called = false;
    await expectLater(CrashGuard(mark).run(() async => called = true), throwsStateError);
    expect(called, isFalse);

    mark.setLastModifiedSync(DateTime.now().subtract(const Duration(days: 8)));
    expect(await CrashGuard(mark).run(() async => mark.readAsStringSync()), 'x');
  });
}
