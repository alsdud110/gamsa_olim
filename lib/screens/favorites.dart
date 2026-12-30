import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../engine/engine.dart';
import '../theme/season.dart';
import '../theme/tokens.dart';
import '../ui/line_break.dart';
import '../ui/motion.dart';
import '../ui/parts.dart';
import 'entry_page.dart';
import 'share_sheet.dart';

class Favorites extends StatelessWidget {
  const Favorites({super.key});

  @override
  Widget build(BuildContext context) {
    final list = AppScope.of(context).favorites;
    return ListView(padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.xl, AppSpace.xl, AppSpace.xxxl), children: [
      const Text('간직한 말씀', style: AppText.title),
      const SizedBox(height: AppSpace.xl),
      if (list.isEmpty) const FlowText('아직 간직한 말씀이 없어요. 말씀 아래 ‘간직하기’를 누르면 여기에 모여요.', style: AppText.body),
      for (final v in list) ...[
        const Hairline(),
        Semantics(
          button: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _open(context, v),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.xl),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                FlowText(v.text, style: AppText.verse.copyWith(fontSize: 18), maxLines: 4),
                const SizedBox(height: AppSpace.sm),
                Text(fullRef(v.ref), style: AppText.label),
              ]),
            ),
          ),
        ),
      ],
      if (list.isNotEmpty) const Hairline(),
    ]);
  }

  void _open(BuildContext context, Verse v) => showAppSheet<void>(
    context,
    (c) => SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpace.xl),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(fullRef(v.ref), style: AppText.headline),
        const SizedBox(height: AppSpace.lg),
        VerseContext(v),
        const SizedBox(height: AppSpace.xl),
        MainButton('카드로 나누기', onTap: () {
          Navigator.pop(c);
          showVerseCard(context, v, Season.of(DateTime.now()));
        }),
        Center(child: TextAction('간직한 말씀에서 빼기', color: AppColors.inkSoft, onTap: () {
          Navigator.pop(c);
          AppScope.read(context).toggleFavorite(v.ref);
          showAppSnack(context, '간직한 말씀에서 뺐어요');
        })),
      ]),
    ),
  );
}
