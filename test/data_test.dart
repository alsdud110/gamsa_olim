import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:gamsa_olim/data/journal.dart';
import 'package:gamsa_olim/engine/engine.dart';
import 'package:gamsa_olim/theme/photo.dart';
import 'package:gamsa_olim/theme/season.dart';
import 'package:gamsa_olim/theme/tokens.dart';
import 'package:material_ui/material_ui.dart' show Color;

Entry e(String d, String a) => Entry(date: d, items: [a, 'b', 'c'], verse: '시4:8', prayer: '기도');

void main() {
  test('백업을 되돌리면 그대로다', () {
    final j = Journal(entries: {'2026-12-30': e('2026-12-30', '밥 "맛"\n있음')}, favorites: {'시4:8'});
    expect(Journal.decode(j.encode()).encode(), j.encode());
  });
  test('합칠 때 이미 있는 날은 지킨다', () {
    final j = Journal(entries: {'2026-12-30': e('2026-12-30', '지금')});
    expect(j.merge(Journal(entries: {'2026-12-30': e('2026-12-30', '옛날'), '2026-12-29': e('2026-12-29', '새것')})), 1);
    expect(j.entries['2026-12-30']!.items.first, '지금');
  });
  test('다른 파일은 거절한다', () {
    for (final s in ['', '[]', '{}', '{"app":"gamsa_olim","version":1,"entries":[{"date":"2026-13-45","items":["a","b","c"],"verse":"x"}],"favorites":[]}']) {
      expect(() => Journal.decode(s), throwsFormatException, reason: s);
    }
  });
  test('교회력', () {
    expect(easterOf(2026), DateTime.utc(2026, 4, 5));
    expect(easterOf(2027), DateTime.utc(2027, 3, 28));
    Season s(int m, int d) => Season.of(DateTime(2026, m, d));
    expect([s(12, 30), s(1, 5), s(1, 6), s(2, 17), s(2, 18), s(4, 4), s(4, 5), s(5, 23), s(5, 24), s(5, 25), s(11, 28), s(11, 29), s(12, 24)], [
      Season.christmas, Season.christmas, Season.ordinary, Season.ordinary, Season.lent, Season.lent, Season.easter, Season.easter, Season.pentecost, Season.ordinary, Season.ordinary, Season.advent, Season.advent,
    ]);
  });

  test('글자는 사진과 종이, 달력 칸 위에서 읽힌다 (4.5:1)', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    double lum(Color c) => c.computeLuminance() + .05;
    double ratio(Color a, Color b) => lum(a) > lum(b) ? lum(a) / lum(b) : lum(b) / lum(a);

    for (final p in Photo.values) {
      final img = (await (await ui.instantiateImageCodec(File(p.asset).readAsBytesSync(), targetWidth: 100)).getNextFrame()).image;
      final px = (await img.toByteData())!, today = img.width > img.height;
      final spot = <double>[
        for (var y = 0; y < img.height * (today ? .5 : .6); y++)
          for (var x = 0; x < img.width * (today ? .55 : 1); x++)
            ratio(p.on, Color(0xFF000000 | px.getUint32((y * img.width + x) * 4) >> 8)),
      ]..sort();
      expect(spot[spot.length ~/ 50], greaterThanOrEqualTo(4.5), reason: p.name); // 필름 입자 2%는 뺀다
    }
    for (final s in Season.values) {
      expect(ratio(s.onField, s.field), greaterThanOrEqualTo(4.5), reason: s.label);
    }
    for (final c in [AppColors.ink, AppColors.inkSoft, AppColors.inkFaint, AppColors.danger]) {
      expect(ratio(c, AppColors.paper), greaterThanOrEqualTo(4.5), reason: '$c');
    }
  });
  test('사진은 모두 쓰이고, 눈 사진은 겨울에만 나온다', () {
    final seen = <Photo>{};
    for (var d = 0; d < 365; d++) {
      for (var h = 0; h < 24; h++) {
        final t = DateTime(2026, 1, 1 + d, h), p = Photo.at(t);
        seen.add(p);
        if (p == Photo.snow) expect(t.month, isIn([12, 1, 2]));
      }
    }
    final verses = [for (final v in jsonDecode(File('assets/verses.json').readAsStringSync())['verses'] as List) Verse.fromJson(v as Map<String, dynamic>)];
    final by = <Photo, int>{};
    for (final v in verses) {
      by.update(Photo.of(v), (n) => n + 1, ifAbsent: () => 1);
    }
    expect({...seen, ...by.keys}, Photo.values.toSet());
    expect(by.values.reduce((a, b) => a > b ? a : b), lessThan(verses.length ~/ 6), reason: '$by'); // 한 장에 몰리지 않는다
  });
}
