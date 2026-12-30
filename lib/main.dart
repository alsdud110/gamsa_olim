import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'screens/shell.dart';
import 'theme/tokens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Pretendard'], await rootBundle.loadString('assets/fonts/OFL-Pretendard.txt'));
    yield LicenseEntryWithLineBreaks(['Nanum Myeongjo'], await rootBundle.loadString('assets/fonts/OFL-NanumMyeongjo.txt'));
  });
  final state = await AppState.load();
  runApp(GamsaOlim(state: state));
  state.warmUp();
}

class GamsaOlim extends StatelessWidget {
  const GamsaOlim({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) => AppScope(
    state: state,
    child: MaterialApp(
      title: '감사올림',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      scrollBehavior: const _NoOverscroll(),
      locale: const Locale('ko'),
      supportedLocales: const [Locale('ko')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const Shell(),
    ),
  );
}

/// 끝까지 스크롤해도 늘어나거나 튕기지 않는다
class _NoOverscroll extends MaterialScrollBehavior {
  const _NoOverscroll();
  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) => child;
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => const ClampingScrollPhysics();
}
