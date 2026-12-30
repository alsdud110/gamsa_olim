import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// 교회력 절기. 달력에 남는 색이 절기를 따라 바뀐다.
enum Season {
  advent('대림절', Color(0xFF573445), Color(0xFFFFF1E6)),
  christmas('성탄절', Color(0xFFE5AE5E), AppColors.ink),
  lent('사순절', Color(0xFF573445), Color(0xFFFFF1E6)),
  easter('부활절', Color(0xFFE5AE5E), AppColors.ink),
  pentecost('성령강림절', Color(0xFF8A3524), Color(0xFFFFF3E8)),
  ordinary('연중', Color(0xFF4C4F2C), Color(0xFFFFF6E3));

  const Season(this.label, this.field, this.onField);
  final String label;

  /// 달력에서 기록한 날의 색과 그 위의 글자
  final Color field, onField;

  static Season of(DateTime d) {
    final day = DateTime.utc(d.year, d.month, d.day);
    if ((d.month == 12 && d.day >= 25) || (d.month == 1 && d.day <= 5)) return christmas;
    final fromEaster = day.difference(easterOf(d.year)).inDays;
    if (fromEaster >= -46 && fromEaster < 0) return lent;
    if (fromEaster >= 0 && fromEaster < 49) return easter;
    if (fromEaster == 49) return pentecost;
    final eve = DateTime.utc(d.year, 12, 24);
    final fourth = eve.subtract(Duration(days: eve.weekday % 7)); // 성탄 전 마지막 주일
    if (!day.isBefore(fourth.subtract(const Duration(days: 21)))) return advent;
    return ordinary;
  }
}

/// 그레고리력 부활절 (Meeus/Jones/Butcher)
DateTime easterOf(int y) {
  final a = y % 19, b = y ~/ 100, c = y % 100, d = b ~/ 4, e = b % 4, f = (b + 8) ~/ 25, g = (b - f + 1) ~/ 3;
  final h = (19 * a + b - d - g + 15) % 30, i = c ~/ 4, k = c % 4, l = (32 + 2 * e + 2 * i - h - k) % 7, m = (a + 11 * h + 22 * l) ~/ 451;
  final n = h + l - 7 * m + 114;
  return DateTime.utc(y, n ~/ 31, n % 31 + 1);
}
