import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/journal.dart';
import '../theme/season.dart';
import '../theme/tokens.dart';
import '../ui/line_break.dart';
import '../ui/motion.dart';
import '../ui/parts.dart';
import '../ui/text_anim.dart';
import 'entry_page.dart';

class Today extends StatefulWidget {
  const Today({super.key, required this.day});
  final DateTime day;
  @override
  State<Today> createState() => _TodayState();
}

class _TodayState extends State<Today> {
  final _c = List.generate(3, (_) => TextEditingController()), _f = List.generate(3, (_) => FocusNode());
  bool _editing = false, _busy = false, _filled = false;

  static const _hints = ['고마웠던 사람', '다행이었던 일', '작게 웃은 순간'];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_filled) return;
    _filled = true;
    _fill(AppScope.read(context).draft);
  }

  @override
  void didUpdateWidget(Today old) {
    super.didUpdateWidget(old);
    if (old.day != widget.day) {
      _editing = false;
      _fill(AppScope.read(context).draft);
    }
  }

  void _fill(List<String> v) {
    for (var i = 0; i < 3; i++) {
      _c[i].text = v[i];
    }
  }

  @override
  void dispose() {
    for (final x in _c) {
      x.dispose();
    }
    for (final x in _f) {
      x.dispose();
    }
    super.dispose();
  }

  Future<void> _find() async {
    final items = [for (final c in _c) c.text.trim()], empty = items.indexWhere((s) => s.isEmpty);
    if (empty >= 0) {
      showAppSnack(context, '${['첫', '두', '세'][empty]} 번째 감사가 비어 있어요');
      _f[empty].requestFocus();
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _busy = true);
    final app = AppScope.read(context), old = app.today;
    try {
      final found = await app.find(items);
      final e = Entry(date: dayKey(DateTime.now()), items: items, verse: found.ranking.first.ref, prayer: old?.prayer ?? '');
      await app.put(e);
      if (!mounted) return;
      setState(() => _editing = false);
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EntryPage(date: e.date, found: found)));
    } catch (e) {
      debugPrint('저장 실패: $e');
      if (mounted) showAppSnack(context, '저장하지 못했어요. 남은 용량을 확인해 주세요');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context), entry = app.today;
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.xl, AppSpace.xl, AppSpace.xxxl),
      children: [
        Text('${koDate(widget.day)}  ${Season.of(widget.day).label}', style: AppText.label),
        const SizedBox(height: AppSpace.sm),
        if (entry != null && !_editing) ..._done(app, entry) else ..._form(entry),
      ],
    );
  }

  List<Widget> _form(Entry? entry) => [
    const LineStagger(children: [Text('오늘 감사한 일', style: AppText.title), Text('세 가지', style: AppText.title)]),
    const SizedBox(height: AppSpace.xl),
    const Hairline(),
    for (var i = 0; i < 3; i++) ...[
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _f[i].requestFocus(),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.lg),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 40, child: ExcludeSemantics(child: Text('${i + 1}', style: AppText.numeral))),
            Expanded(
              child: TextField(
                controller: _c[i],
                focusNode: _f[i],
                enabled: !_busy,
                minLines: 1,
                maxLines: 5,
                maxLength: 200,
                textInputAction: i < 2 ? TextInputAction.next : TextInputAction.done,
                onSubmitted: (_) => i < 2 ? _f[i + 1].requestFocus() : _f[i].unfocus(),
                onChanged: (_) => entry == null ? AppScope.read(context).saveDraft([for (final c in _c) c.text]) : null,
                style: AppText.body,
                decoration: InputDecoration(hintText: _hints[i], hintStyle: AppText.body.copyWith(color: AppColors.inkFaint), border: InputBorder.none, counterText: '', isDense: true, contentPadding: const EdgeInsets.symmetric(vertical: AppSpace.sm)),
              ),
            ),
          ]),
        ),
      ),
      const Hairline(),
    ],
    const SizedBox(height: AppSpace.xl),
    MainButton(
      '말씀 찾기',
      onTap: _busy ? null : _find,
      child: _busy
          ? Row(mainAxisSize: MainAxisSize.min, children: [
              const LinearSpinner(size: 20, color: Colors.white),
              const SizedBox(width: AppSpace.md),
              Flexible(child: Text('세 가지를 함께 읽고 있어요', style: AppText.body.copyWith(color: Colors.white))),
            ])
          : null,
    ),
    if (_editing && !_busy) Center(child: TextAction('그만두기', color: AppColors.inkSoft, onTap: () => setState(() => _editing = false))),
  ];

  List<Widget> _done(AppState app, Entry e) {
    final v = app.verse(e.verse), season = Season.of(e.day);
    return [
      const Text('오늘 받은 말씀', style: AppText.title),
      const SizedBox(height: AppSpace.xl),
      if (v != null)
        Semantics(
          button: true,
          child: GestureDetector(
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EntryPage(date: e.date))),
            child: VerseField(
              season: season,
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.xl),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  FlowText(v.text, style: AppText.verse.copyWith(fontSize: 20, color: season.onField), maxLines: 6),
                  const SizedBox(height: AppSpace.lg),
                  Text(fullRef(v.ref), style: AppText.label.copyWith(color: season.onField)),
                  const SizedBox(height: AppSpace.xl),
                  Text(e.prayer.isEmpty ? '묵상하고 기도 적기' : '말씀과 기도 다시 보기', style: AppText.label.copyWith(color: season.onField, decoration: TextDecoration.underline, decorationColor: season.onField)),
                ]),
              ),
            ),
          ),
        ),
      const SizedBox(height: AppSpace.sm),
      for (var i = 0; i < 3; i++) ...[ThanksLine(i + 1, e.items[i]), const Hairline()],
      TextAction('감사 고쳐 쓰기', color: AppColors.inkSoft, onTap: () {
        _fill(e.items);
        setState(() => _editing = true);
      }),
    ];
  }
}
