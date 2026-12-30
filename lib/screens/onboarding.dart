import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../services/reminder.dart';
import '../theme/season.dart';
import '../theme/tokens.dart';
import '../ui/line_break.dart';
import '../ui/motion.dart';
import '../ui/parts.dart';
import '../ui/text_anim.dart';
import '../ui/time_sheet.dart';

class Onboarding extends StatefulWidget {
  const Onboarding({super.key});
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  int _page = 0;
  int _minutes = 21 * 60 + 30;
  bool _busy = false;

  static const _titles = [
    ['감사 셋을 적으면', '말씀 한 절을 찾아드려요'],
    ['적은 글은', '이 휴대폰에 남아요'],
    ['하루를 닫을 때', '알려드릴까요?'],
  ];
  static const _bodies = [
    '세 가지를 함께 읽고, 오늘에 어울리는 구절을 성경에서 골라요. 앞뒤 구절과 짧은 해설도 같이 보여드려요.',
    '가입도 로그인도 없고, 저희에게도 보내지 않아요. 인터넷이 끊겨도 말씀을 찾아요.',
    '하루 한 번만 울려요. 나중에 설정에서 꺼도 돼요.',
  ];

  Future<void> _finish({required bool remind}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final app = AppScope.read(context);
    if (remind) {
      final ok = await Reminder.schedule(_minutes);
      if (ok) {
        await app.setReminder(_minutes);
      } else if (mounted) {
        showAppSnack(context, '알림이 꺼져 있어요. 휴대폰 설정에서 켤 수 있어요');
      }
    }
    await app.finishOnboarding();
  }

  Future<void> _pick() async {
    final m = await pickTime(context, _minutes);
    if (m != null && mounted) setState(() => _minutes = m);
  }

  @override
  Widget build(BuildContext context) {
    final season = Season.of(DateTime.now()), last = _page == 2;
    return PopScope(
      canPop: _page == 0,
      onPopInvokedWithResult: (did, _) => did ? null : setState(() => _page--),
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: IntrinsicHeight(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(
                    child: VerseField(
                      season: season,
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.sm, AppSpace.xl, AppSpace.xxl),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                              Text('감사올림', style: AppText.headline.copyWith(color: season.onField)),
                              if (!last) TextAction('건너뛰기', color: season.onField, onTap: () => _finish(remind: false)) else const SizedBox(height: AppSize.tap),
                            ]),
                            const SizedBox(height: AppSpace.xl),
                            switch (_page) {
                              0 => _Example(season.onField),
                              1 => _Kept(season),
                              _ => _Clock(_minutes, season.onField, onTap: _pick),
                            },
                            const Spacer(),
                            const SizedBox(height: AppSpace.xxl),
                            LineStagger(key: ValueKey(_page), children: [for (final l in _titles[_page]) Text(l.keepAll, style: AppText.title.copyWith(color: season.onField))]),
                          ]),
                        ),
                      ),
                    ),
                  ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpace.xl),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        ConstrainedBox(constraints: const BoxConstraints(minHeight: AppSize.tap), child: FlowText(_bodies[_page], style: AppText.body.copyWith(color: AppColors.inkSoft))),
                        const SizedBox(height: AppSpace.xl),
                        MainButton(last ? '이 시각에 알림 받기' : '다음', onTap: _busy ? null : () => last ? _finish(remind: true) : setState(() => _page++)),
                        if (last) Center(child: TextAction('알림 없이 시작하기', color: AppColors.inkSoft, onTap: () => _finish(remind: false))) else const SizedBox(height: AppSize.tap),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 추천 엔진이 실제로 고른 결과 (data/eval 의 한 묶음)
class _Example extends StatelessWidget {
  const _Example(this.color);
  final Color color;
  static const _items = ['첫눈 온 거 사무실 창문으로 봤다', '점심에 햇볕 쬐면서 한 바퀴 걸음', '퇴근길 노을이 분홍색이었다'];

  @override
  Widget build(BuildContext context) {
    final v = AppScope.read(context).verse('창8:22')!;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final (i, t) in _items.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.md),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            NumberColumn('${i + 1}', width: AppSpace.xl, style: AppText.headline.copyWith(color: color)),
            Expanded(child: FlowText(t, style: AppText.body.copyWith(color: color))),
          ]),
        ),
      const SizedBox(height: AppSpace.md),
      SizedBox(height: 1, width: double.infinity, child: ColoredBox(color: color)),
      const SizedBox(height: AppSpace.lg),
      FlowText(v.text, style: AppText.verseMedium.copyWith(color: color)),
      const SizedBox(height: AppSpace.sm),
      Text(fullRef(v.ref), style: AppText.label.copyWith(color: color)),
    ]);
  }
}

/// 기록이 쌓인 달력
class _Kept extends StatelessWidget {
  const _Kept(this.season);
  final Season season;
  static const _days = {2, 3, 5, 6, 8, 11, 12, 13, 15, 17, 18, 19, 20};

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Column(children: [
      for (var r = 0; r < 4; r++)
        Row(children: [
          for (var n = r * 7 + 1; n <= r * 7 + 7; n++)
            Expanded(
              child: Container(
                height: AppSize.tap - AppSpace.xs,
                margin: const EdgeInsets.all(AppSpace.xs / 2),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: _days.contains(n) ? season.onField : null, borderRadius: BorderRadius.circular(AppSize.radius)),
                child: FitLine('$n', alignment: Alignment.center, style: AppText.figure.copyWith(color: _days.contains(n) ? season.field : season.onField)),
              ),
            ),
        ]),
    ]),
  );
}

/// 눌러서 바꾸는 알림 시각
class _Clock extends StatelessWidget {
  const _Clock(this.minutes, this.color, {required this.onTap});
  final int minutes;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(koHalf(minutes), style: AppText.headline.copyWith(color: color)),
        FitLine('${(minutes ~/ 60 + 11) % 12 + 1}:${(minutes % 60).toString().padLeft(2, '0')}', style: AppText.clock.copyWith(color: color)),
        const SizedBox(height: AppSpace.sm),
        Text('시각 바꾸기', style: AppText.label.copyWith(color: color, decoration: TextDecoration.underline, decorationColor: color)),
      ]),
    ),
  );
}
