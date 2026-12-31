import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gamsa_olim/app_state.dart';
import 'package:gamsa_olim/data/journal.dart';
import 'package:gamsa_olim/engine/engine.dart';
import 'package:gamsa_olim/main.dart';
import 'package:gamsa_olim/screens/entry_page.dart';
import 'package:gamsa_olim/screens/support.dart';
import 'package:gamsa_olim/ui/line_break.dart';
import 'package:gamsa_olim/ui/parts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 화면이 글자 크기 세 단계에서 넘치지 않는지, 적은 것이 저장되는지 본다.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;

  setUpAll(() async {
    for (final f in {'Pretendard': ['Regular', 'Medium', 'SemiBold'], 'NanumMyeongjo': ['Regular', 'ExtraBold']}.entries) {
      final l = FontLoader(f.key);
      for (final w in f.value) {
        l.addFont(File('assets/fonts/${f.key}-$w.ttf').readAsBytes().then((b) => b.buffer.asByteData()));
      }
      await l.load();
    }
  });
  setUp(() {
    dir = Directory.systemTemp.createTempSync('gamsa');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  /// 화면의 글이 낱말 중간에서 끊기거나 말줄임으로 잘리지 않는지
  void checkBreaks(WidgetTester t) {
    for (final p in t.renderObjectList<RenderParagraph>(find.byType(RichText, skipOffstage: true))) {
      final s = p.text.toPlainText();
      if (!RegExp('[가-힣]').hasMatch(s) || !p.softWrap) continue;
      if (p.maxLines == null) expect(p.didExceedMaxLines, isFalse, reason: s);
      double? y;
      for (var i = 0; i < s.length; i++) {
        final b = p.getBoxesForSelection(TextSelection(baseOffset: i, extentOffset: i + 1));
        if (s[i] == '\u2060' || b.isEmpty) continue;
        if (y != null && b.first.top > y + 8) {
          final before = s.substring(0, i).replaceAll('\u2060', '');
          expect(before.endsWith(' ') || before.endsWith('\n'), isTrue, reason: '낱말 중간 줄바꿈: ${before.split('\n').last}|${s[i]}');
        }
        y = b.first.top;
      }
    }
  }

  Future<AppState> open(WidgetTester t, {double scale = 1, Entry? entry}) async {
    t.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    SharedPreferences.setMockInitialValues({});
    final app = (await t.runAsync(() async {
      final a = await AppState.load();
      if (entry != null) await a.put(entry);
      return a;
    }))!;
    await t.pumpWidget(GamsaOlim(state: app));
    await t.pump(const Duration(seconds: 2));
    return app;
  }

  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('처음 켜면 바로 감사 쓰는 화면 x$scale', (t) async {
      await open(t, scale: scale);
      expect(find.text('오늘 감사한 일'.keepAll), findsOneWidget);
      expect(find.byType(TextField), scale < 2 ? findsNWidgets(3) : findsWidgets);
      checkBreaks(t);
    });

    testWidgets('탭과 기록 화면 x$scale', (t) async {
      final e = Entry(date: dayKey(DateTime.now()), items: ['아이가 처음으로 혼자 신발을 신었다', '점심에 동료가 커피를 사 줬다', '퇴근길에 노을이 예뻤다'], verse: '시128:3', prayer: '고맙습니다');
      final app = await open(t, scale: scale, entry: e);
      await t.runAsync(() => app.toggleFavorite('시128:3'));
      Future<void> look() async {
        await t.pump(const Duration(seconds: 1));
        checkBreaks(t);
        await t.drag(find.byType(ListView).hitTestable().first, const Offset(0, -900));
        await t.pump(const Duration(seconds: 1));
      }

      await t.tap(find.byTooltip('설정'));
      await t.pumpAndSettle();
      await look();
      expect(find.text('오픈소스 라이선스'.keepAll), findsOneWidget);
      await t.tap(find.text('닫기'.keepAll));
      await t.pumpAndSettle();
      await t.tap(find.text('기록'));
      await t.pump(const Duration(seconds: 1));
      await t.ensureVisible(find.text('간직한 말씀'.keepAll));
      await t.pumpAndSettle();
      await t.tap(find.text('간직한 말씀'.keepAll));
      await t.pumpAndSettle();
      await look();
      await t.tap(find.text('닫기'.keepAll));
      await t.pumpAndSettle();
      await look();
      await t.tap(find.text('오늘'));
      await look();
      final v = app.verse(e.verse)!;
      t.state<NavigatorState>(find.byType(Navigator)).push(MaterialPageRoute<void>(builder: (_) => EntryPage(date: e.date, found: Found(level: Level.hard, ranking: [v, app.engine.verses.first], links: const {}, matched: false))));
      await t.pump();
      await t.pump(const Duration(seconds: 2));
      checkBreaks(t);
      expect(find.text('시편 128:3'.keepAll), findsWidgets);
      await t.drag(find.byType(ListView).hitTestable().first, const Offset(0, -700));
      await t.pump(const Duration(seconds: 1));
      expect(find.textContaining('109'.keepAll), findsWidgets);
    });
  }

  testWidgets('위기일 때만 자살예방상담전화라고 쓰고, 번호는 늘 보인다', (t) async {
    for (final crisis in [true, false]) {
      await t.pumpWidget(MaterialApp(home: Material(child: SupportNote(crisis: crisis))));
      expect(find.textContaining('자살'.keepAll), crisis ? findsOneWidget : findsNothing);
      expect(find.textContaining('109'.keepAll), findsOneWidget);
      checkBreaks(t);
    }
  });

  testWidgets('비어 있으면 알려주고 저장하지 않는다', (t) async {
    final app = await open(t);
    await t.tap(find.text('감사 올리기'));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('첫 번째 감사가 비어 있어요'.keepAll), findsOneWidget);
    expect(app.today, isNull);
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('지우기는 한 번 더 묻고, 지우면 기록이 사라진다', (t) async {
    final e = Entry(date: dayKey(DateTime.now()), items: ['가', '나', '다'], verse: '시128:3');
    final app = await open(t, entry: e);
    t.state<NavigatorState>(find.byType(Navigator)).push(MaterialPageRoute<void>(builder: (_) => EntryPage(date: e.date)));
    await t.pumpAndSettle();
    for (final answer in ['그대로 두기'.keepAll, '지우기']) {
      await t.scrollUntilVisible(find.text('이날의 기록 지우기'.keepAll), 300, scrollable: find.byType(Scrollable).hitTestable().first);
      await t.pumpAndSettle();
      await t.tap(find.text('이날의 기록 지우기'.keepAll));
      await t.pumpAndSettle();
      await t.tap(find.text(answer));
      await t.pumpAndSettle();
      expect(app.today, answer == '지우기' ? isNull : isNotNull);
    }
    expect(find.text('감사 올리기'), findsOneWidget);
  });

  testWidgets('오늘 기록은 오늘의 감사, 지난 기록은 이날의 감사', (t) async {
    final now = DateTime.now();
    final app = await open(t);
    for (final (day, title) in [(now, '오늘의 감사'), (DateTime(now.year, now.month, now.day - 3), '이날의 감사')]) {
      final e = Entry(date: dayKey(day), items: ['가', '나', '다'], verse: '시128:3');
      await t.runAsync(() => app.put(e));
      t.state<NavigatorState>(find.byType(Navigator)).push(MaterialPageRoute<void>(builder: (_) => EntryPage(date: e.date)));
      await t.pumpAndSettle();
      expect(find.text(title.keepAll).hitTestable(), findsOneWidget);
    }
  });

  testWidgets('저장한 기록은 다시 열어도 있고, 깨진 파일은 따로 남긴다', (t) async {
    await t.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      final a = await AppState.load();
      final e = Entry(date: '2026-12-29', items: ['가', '나', '다'], verse: '시128:3');
      await Future.wait([a.put(e), a.put(e.copyWith(prayer: '마지막'))]);
      expect((await AppState.load()).entryOn(DateTime(2026, 12, 29))!.prayer, '마지막');
      File('${dir.path}/journal.json').writeAsStringSync('{깨짐');
      final b = await AppState.load();
      expect(b.recovered, isTrue);
      expect(dir.listSync().where((f) => f.path.contains('.broken-')).length, 1);
    });
  });

  testWidgets('모든 구절 이름을 온전히 읽는다', (t) async {
    final a = await open(t);
    for (final v in a.engine.verses) {
      expect(fullRef(v.ref).split(' ').first.length, greaterThan(1), reason: v.ref);
    }
  });
}
