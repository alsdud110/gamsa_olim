import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../theme/tokens.dart';
import '../ui/line_break.dart';
import '../ui/motion.dart';
import '../ui/parts.dart';
import 'calendar.dart';
import 'favorites.dart';
import 'settings.dart';
import 'today.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int _tab = 0;
  static const _tabs = ['오늘', '달력', '말씀', '설정'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && AppScope.read(context).recovered) showAppSnack(context, '이전 기록을 읽지 못해 새로 시작했어요');
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // 자정을 넘겨 돌아오면 날짜를 새로 그린다
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) => s == AppLifecycleState.resumed ? setState(() {}) : null;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(bottom: false, child: IndexedStack(index: _tab, children: [Today(day: DateUtils.dateOnly(DateTime.now())), const CalendarTab(), const Favorites(), const Settings()])),
    bottomNavigationBar: ColoredBox(
      color: AppColors.paper,
      child: SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Hairline(),
          Row(children: [
            for (var i = 0; i < 4; i++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: _tab == i,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      FocusManager.instance.primaryFocus?.unfocus();
                      setState(() => _tab = i);
                    },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: AppSize.button),
                      child: Center(
                        child: FitLine(_tabs[i], alignment: Alignment.center, style: AppText.body.copyWith(fontWeight: _tab == i ? FontWeight.w600 : FontWeight.w400, color: _tab == i ? AppColors.ink : AppColors.inkFaint)),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ]),
      ),
    ),
  );
}
