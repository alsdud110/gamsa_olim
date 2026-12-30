import 'package:material_ui/material_ui.dart';

/// 작은 기도서: 등불빛 종이와 밤색 잉크, 명조로 앉힌 말씀, 창가의 필름 사진(photo.dart). 달력은 절기 색(season.dart).
abstract final class AppColors {
  static const ink = Color(0xFF33231A);
  static const inkSoft = Color(0xFF5F4A3C);
  static const inkFaint = Color(0xFF7A6251);
  static const paper = Color(0xFFFBF3E6);
  static const onInk = Color(0xFFFFF8EC);
  static const card = Color(0xFFFFFBF4);
  static const line = Color(0xFFE6D8C3);
  static const danger = Color(0xFF9A2F24);
}

abstract final class AppSpace {
  static const xs = 4.0, sm = 8.0, md = 12.0, lg = 16.0, xl = 24.0, xxl = 32.0, xxxl = 48.0;
}

/// 간격이 아닌 고정 크기. 누르는 자리는 tap 이상
abstract final class AppSize {
  static const radius = 10.0, icon = 20.0, tap = 48.0, button = 56.0, number = 40.0, wheel = 200.0, photoGap = 184.0;
  static const double verseGap = 256; // 말씀 아래, 풍경이 차지하는 높이
}

abstract final class AppText {
  /// 안내와 입력
  static const family = 'Pretendard';

  /// 말씀·제목·숫자
  static const serif = 'NanumMyeongjo';

  static const verse = TextStyle(fontFamily: serif, fontSize: 24, height: 1.75, letterSpacing: -.4, color: AppColors.ink);
  static final verseLarge = verse.copyWith(fontSize: 28);
  static final verseMedium = verse.copyWith(fontSize: 20, letterSpacing: 0);
  static final verseSmall = verse.copyWith(fontSize: 16, letterSpacing: 0);

  static const numeral = TextStyle(fontFamily: serif, fontSize: 32, fontWeight: FontWeight.w800, height: 1.1, color: AppColors.ink);
  static const title = TextStyle(fontFamily: serif, fontSize: 28, fontWeight: FontWeight.w800, height: 1.4, letterSpacing: -.8, color: AppColors.ink);
  static const headline = TextStyle(fontFamily: serif, fontSize: 20, fontWeight: FontWeight.w800, height: 1.4, letterSpacing: -.4, color: AppColors.ink);
  static const body = TextStyle(fontFamily: family, fontSize: 16, height: 1.6, color: AppColors.ink);

  /// 달력처럼 줄을 맞춰 서는 숫자
  static final figure = body.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
  static const label = TextStyle(fontFamily: family, fontSize: 14, fontWeight: FontWeight.w600, height: 1.4, color: AppColors.inkSoft);
  static const caption = TextStyle(fontFamily: family, fontSize: 13, height: 1.45, color: AppColors.inkFaint);
}

ThemeData buildTheme() {
  final base = ThemeData(useMaterial3: true, colorSchemeSeed: const Color(0xFFB9702F), fontFamily: AppText.family);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.paper,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    textSelectionTheme: const TextSelectionThemeData(cursorColor: AppColors.ink, selectionHandleColor: AppColors.ink, selectionColor: Color(0x44D9974A)),
    textTheme: base.textTheme.apply(bodyColor: AppColors.ink, displayColor: AppColors.ink),
  );
}
