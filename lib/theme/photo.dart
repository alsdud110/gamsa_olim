import 'package:flutter/services.dart';

import '../engine/engine.dart';
import 'tokens.dart';

/// 앱에 쓰는 필름 사진. 목록과 색은 tool/photos.mjs 가 재서 알려 준다.
/// 글자는 사진의 빈 곳(위쪽, 오늘 화면은 왼쪽)에 앉는다.
enum Photo {
  bread('today_bread', Color(0xFFD6BFAA)),
  day('today_day', Color(0xFFC9A37B)),
  door('today_door', Color(0xFFCAA277)),
  evening('today_evening', Color(0xFFF7CCA6)),
  laundry('today_laundry', Color(0xFFF2EAE5)),
  lighthouse('today_lighthouse', Color(0xFFF6D4BE)),
  morning('today_morning', Color(0xFFBE9A75)),
  night('today_night', Color(0xFF6C4216), dark: true),
  snow('today_snow', Color(0xFF6A3A0E), dark: true),
  stove('today_stove', Color(0xFF855B30), dark: true),
  basket('verse_basket', Color(0xFFF4E7DF)),
  bridge('verse_bridge', Color(0xFFF5E2D5)),
  candle('verse_candle', Color(0xFFD19E72)),
  clouds('verse_clouds', Color(0xFFF3DED3)),
  daisies('verse_daisies', Color(0xFFF3DCCF)),
  dock('verse_dock', Color(0xFFF3D9C6)),
  hills('verse_hills', Color(0xFFECD3C5)),
  lake('verse_lake', Color(0xFFF5CCAE)),
  lamp('verse_lamp', Color(0xFFDCA66E)),
  moon('verse_moon', Color(0xFF1A2430), dark: true),
  olive('verse_olive', Color(0xFFE9D5CC)),
  path('verse_path', Color(0xFFF6D6BB)),
  rain('verse_rain', Color(0xFFEAD9D1)),
  road('verse_road', Color(0xFFF7DECC)),
  seat('verse_seat', Color(0xFFD4B087)),
  shore('verse_shore', Color(0xFFF8E2D6)),
  sprout('verse_sprout', Color(0xFFF6E6D8)),
  stars('verse_stars', Color(0xFF424546), dark: true),
  stream('verse_stream', Color(0xFFF6E8E1)),
  table('verse_table', Color(0xFFF5DACB)),
  tent('verse_tent', Color(0xFF0F151A), dark: true),
  vineyard('verse_vineyard', Color(0xFFF8E6DD)),
  wheat('verse_wheat', Color(0xFFE8C19D));

  const Photo(this._name, this.tone, {this.dark = false});
  final String _name;

  /// 사진이 뜨기 전에 깔리는 색
  final Color tone;
  final bool dark;

  String get asset => 'assets/photo/$_name.webp';
  Color get on => dark ? AppColors.onInk : AppColors.ink;
  SystemUiOverlayStyle get bars => dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;

  /// 오늘 화면은 시간을 따라가고, 같은 시간대에서는 날마다 바뀐다. 눈과 난로는 추운 달에만 나온다
  static Photo at(DateTime t) {
    final cold = t.month >= 11 || t.month <= 3, winter = t.month == 12 || t.month <= 2;
    final set = switch (t.hour) {
      >= 5 && < 11 => const [morning, bread, door],
      >= 11 && < 17 => const [day, laundry],
      >= 17 && < 20 => const [evening, lighthouse],
      _ => [night, if (cold) stove, if (winter) snow],
    };
    return set[DateTime.utc(t.year, t.month, t.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay % set.length];
  }

  /// 구절의 가장 큰 주제에 맞춘다. 같은 구절은 늘 같은 사진이다
  static Photo of(Verse v) {
    final top = v.themes.entries.fold<MapEntry<String, int>?>(null, (a, b) => a == null || b.value > a.value ? b : a)?.key;
    final set = switch (top) {
      'family' || 'parents' || 'child' || 'people' => const [olive, table],
      'provision' || 'food' || 'giving' => const [wheat, basket, vineyard],
      'work' => const [dock, wheat, vineyard],
      'guidance' => const [path, road, bridge],
      'growth' || 'health' => const [sprout, stream],
      'nature' || 'worship' => const [hills, clouds, daisies],
      'joy' => const [daisies, path],
      'rest' || 'day' => const [lake, seat, shore],
      'forgive' => const [rain, stream],
      'safety' || 'prayer' => const [stars, tent, moon],
      _ => const [candle, lamp, shore, moon, rain, seat],
    };
    return set[v.ref.codeUnits.fold(0, (a, b) => a + b) % set.length];
  }
}
