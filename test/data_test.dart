import 'package:flutter_test/flutter_test.dart';
import 'package:gamsa_olim/data/journal.dart';
import 'package:gamsa_olim/theme/season.dart';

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
}
