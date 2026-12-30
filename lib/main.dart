import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'screens/onboarding.dart';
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
      locale: const Locale('ko'),
      supportedLocales: const [Locale('ko')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Builder(builder: (c) => AppScope.of(c).onboarded ? const Shell() : const Onboarding()),
    ),
  );
}
