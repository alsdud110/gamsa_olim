import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../theme/season.dart';
import '../theme/tokens.dart';
import '../ui/line_break.dart';
import '../ui/parts.dart';
import 'entry_page.dart';
import 'favorites.dart';

class CalendarTab extends StatefulWidget {
  const CalendarTab({super.key});
  @override
  State<CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends State<CalendarTab> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  void _move(int d) => setState(() => _month = DateTime(_month.year, _month.month + d));
  void _open(String date) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EntryPage(date: date)));

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context), now = DateTime.now(), list = app.entriesIn(_month.year, _month.month);
    final lead = _month.weekday % 7, days = DateUtils.getDaysInMonth(_month.year, _month.month), rows = ((lead + days) / 7).ceil();
    final canNext = DateTime(_month.year, _month.month + 1).isBefore(now);
    return ListView(padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.xl, AppSpace.xl, AppSpace.xxxl), children: [
      Text('${_month.year}년', style: AppText.label),
      Row(children: [
        Expanded(child: FlowText('${_month.month}월', style: AppText.title)),
        IconButton(tooltip: '지난달', onPressed: () => _move(-1), icon: const Icon(Icons.chevron_left, size: AppSize.icon, color: AppColors.ink)),
        IconButton(tooltip: '다음 달', onPressed: canNext ? () => _move(1) : null, icon: Icon(Icons.chevron_right, size: AppSize.icon, color: canNext ? AppColors.ink : AppColors.line)),
      ]),
      const SizedBox(height: AppSpace.lg),
      Row(children: [for (final w in ['일', '월', '화', '수', '목', '금', '토']) Expanded(child: Center(child: Text(w, style: AppText.caption)))]),
      const SizedBox(height: AppSpace.sm),
      for (var r = 0; r < rows; r++)
        Row(children: [
          for (var c = 0; c < 7; c++)
            Expanded(child: () {
              final n = r * 7 + c - lead + 1;
              if (n < 1 || n > days) return const SizedBox(height: AppSize.tap);
              final d = DateTime(_month.year, _month.month, n), e = app.entryOn(d), s = Season.of(d), today = DateUtils.isSameDay(d, now);
              return Semantics(
                button: e != null,
                label: '${koDate(d)}${e == null ? '' : ', 기록 있음'}',
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: e == null ? null : () => _open(e.date),
                  child: Container(
                    height: AppSize.tap - AppSpace.xs,
                    margin: const EdgeInsets.all(AppSpace.xs / 2),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: e == null ? null : s.field, borderRadius: BorderRadius.circular(AppSize.radius), border: today ? Border.all(color: AppColors.ink, width: 1.5) : null),
                    child: FitLine('$n', alignment: Alignment.center, style: AppText.figure.copyWith(fontWeight: e == null ? FontWeight.w400 : FontWeight.w600, color: e != null ? s.onField : d.isAfter(now) ? AppColors.inkFaint : AppColors.ink)),
                  ),
                ),
              );
            }()),
        ]),
      if (app.favorites.isNotEmpty) ...[
        const SizedBox(height: AppSpace.lg),
        const Hairline(),
        LinkRow('간직한 말씀', value: '${app.favorites.length}', onTap: () => SubPage.open(context, const Favorites())),
      ],
      const SizedBox(height: AppSpace.xl),
      FlowText(list.isEmpty ? '이달에는 아직 기록이 없어요' : '${list.length}일의 감사', style: AppText.headline),
      const SizedBox(height: AppSpace.sm),
      for (final e in list) ...[
        const Hairline(),
        Semantics(
          button: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _open(e.date),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.lg),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                NumberColumn('${e.day.day}'),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    FlowText(e.items.join(', '), style: AppText.body, maxLines: 2),
                    const SizedBox(height: AppSpace.xs),
                    Text(fullRef(e.verse).keepAll, style: AppText.caption),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ],
    ]);
  }
}
