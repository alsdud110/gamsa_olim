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
    '하루 한 번, 정한 시각에만 울려요. 나중에 설정에서 꺼도 돼요.',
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
                              if (!last) TextAction('건너뛰기', color: season.onField, onTap: () => _finish(remind: false)) else const SizedBox(height: 48),
                            ]),
                            const Spacer(),
                            const SizedBox(height: AppSpace.xxxl),
                            Text('${_page + 1}', style: AppText.numeral.copyWith(fontSize: 120, height: 1, color: season.onField)),
                            const SizedBox(height: AppSpace.lg),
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
                        ConstrainedBox(constraints: const BoxConstraints(minHeight: 80), child: FlowText(_bodies[_page], style: AppText.body.copyWith(color: AppColors.inkSoft))),
                        if (last) ...[
                          const Hairline(),
                          TextAction('${koTime(_minutes)}   바꾸기', onTap: () async {
                            final m = await pickTime(context, _minutes);
                            if (m != null) setState(() => _minutes = m);
                          }),
                          const Hairline(),
                        ],
                        const SizedBox(height: AppSpace.xl),
                        MainButton(last ? '이 시각에 알림 받기' : '다음', onTap: _busy ? null : () => last ? _finish(remind: true) : setState(() => _page++)),
                        if (last) Center(child: TextAction('알림 없이 시작하기', color: AppColors.inkSoft, onTap: () => _finish(remind: false))) else const SizedBox(height: 48),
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
