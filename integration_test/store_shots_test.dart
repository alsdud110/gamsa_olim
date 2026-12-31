// 스토어 스크린샷용 화면 순회. 화면마다 "SHOT:이름"을 찍고 멈추면 tool/store_shots.sh 가 기기 화면을 캡처한다.
// 지난 기록을 몇 개 넣으므로 찍은 뒤에는 앱을 지우고 다시 깐다.
import 'package:flutter_test/flutter_test.dart';
import 'package:gamsa_olim/app_state.dart';
import 'package:gamsa_olim/data/journal.dart';
import 'package:gamsa_olim/main.dart';
import 'package:gamsa_olim/ui/line_break.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> wait(WidgetTester t, int ms) async {
    for (var i = 0; i < ms ~/ 50; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> shot(WidgetTester t, String name) async {
    print('SHOT:$name'); // ignore: avoid_print
    await wait(t, 3000);
  }

  testWidgets('스토어 스크린샷', (t) async {
    final app = (await t.runAsync(() async {
      final a = await AppState.load();
      final now = DateTime.now();
      const past = [
        (['아이가 처음으로 혼자 신발을 신었다', '점심에 동료가 커피를 사 줬다', '퇴근길에 노을이 예뻤다'], '시128:3'),
        (['엄마랑 오랜만에 통화했다', '김치찌개가 맛있게 끓었다', '일찍 잠들었다'], '전3:13'),
        (['친구가 먼저 안부를 물어 줬다', '버스가 바로 왔다', '비가 그쳤다'], '시133:1'),
        (['예배 찬양이 마음에 남았다', '청년부 사람들과 밥을 먹었다', '집에 무사히 왔다'], '롬12:15'),
        (['따뜻한 아침밥', '맡은 일을 잘 끝냈다', '푹 쉬었다'], '마6:11'),
      ];
      for (var i = 0; i < past.length; i++) {
        await a.put(Entry(date: dayKey(now.subtract(Duration(days: [2, 3, 5, 6, 8][i]))), items: past[i].$1, verse: past[i].$2));
      }
      await a.toggleFavorite('시128:3');
      await a.toggleFavorite('전3:13');
      await a.warmUp();
      return a;
    }))!;
    await t.pumpWidget(GamsaOlim(state: app));
    await wait(t, 3000);
    await shot(t, '01_today');

    final fields = find.byType(TextField);
    for (final (i, s) in ['딸이 아침에 먼저 안아 주었다', '점심에 동료가 따뜻한 커피를 건넸다', '퇴근길 하늘이 참 맑았다'].indexed) {
      await t.enterText(fields.at(i), s);
      await wait(t, 300);
    }
    FocusManager.instance.primaryFocus?.unfocus();
    await wait(t, 1500);
    await shot(t, '02_written');

    await t.tap(find.text('감사 올리기'));
    for (var i = 0; i < 60 && find.text('간직하기'.keepAll).evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
      await wait(t, 200);
    }
    await wait(t, 5000);
    await shot(t, '03_verse');

    // 글자를 keepAll 로 감싼 곳과 아닌 곳이 섞여 있어 둘 다 찾는다
    Finder text(String s) => find.text(s).evaluate().isNotEmpty ? find.text(s) : find.text(s.keepAll);
    await t.tap(text('닫기').first);
    await wait(t, 2000);
    await t.tap(text('기록'));
    await wait(t, 3000);
    await shot(t, '04_record');

    await t.ensureVisible(text('간직한 말씀'));
    await wait(t, 1000);
    await t.tap(text('간직한 말씀'));
    await wait(t, 3000);
    await shot(t, '05_favorites');
  }, timeout: Timeout.none);
}
