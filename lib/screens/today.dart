import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/journal.dart';
import '../theme/photo.dart';
import '../theme/tokens.dart';
import '../ui/line_break.dart';
import '../ui/motion.dart';
import '../ui/parts.dart';
import '../ui/text_anim.dart';
import '../ui/photo_field.dart';
import 'entry_page.dart';
import 'settings.dart';

class Today extends StatefulWidget {
  const Today({super.key, required this.day});
  final DateTime day;
  @override
  State<Today> createState() => _TodayState();
}

class _TodayState extends State<Today> {
  final _c = List.generate(3, (_) => TextEditingController()), _f = List.generate(3, (_) => FocusNode());
  bool _editing = false, _busy = false, _filled = false;

  // 정해진 주제처럼 보이지 않게 칸마다 여러 예시를 돌아가며 쓴다
  static const _hints = [
    ['먼저 안부를 물어 준 친구', '따뜻한 아침밥', '무사히 끝난 하루'],
    ['맑게 갠 하늘', '제때 온 버스', '푹 자고 일어난 아침'],
    ['동료가 건넨 커피 한 잔', '아이의 엉뚱한 말', '작게 웃은 순간'],
  ];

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
    final app = AppScope.of(context), entry = app.today, done = entry != null && !_editing;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _photo(app, done ? entry : null),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.sm, AppSpace.xl, AppSpace.xxxl),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: done ? _done(entry) : _form(entry)),
        ),
      ],
    );
  }

  /// 사진이 있는 윗면. 쓰는 동안은 지금 시간의 방이, 말씀을 받은 뒤에는 말씀의 풍경이 나온다
  Widget _photo(AppState app, Entry? e) {
    final v = e == null ? null : app.verse(e.verse), photo = v == null ? Photo.at(DateTime.now()) : Photo.of(v), on = photo.on;
    final gap = MediaQuery.textScalerOf(context).scale(AppSize.verseGap);
    return AnnotatedRegion(
      value: photo.bars,
      child: PhotoField(
        photo: photo,
        alignment: v == null ? Alignment.bottomRight : Alignment.bottomCenter,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.sm, AppSpace.xl, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: FlowText(koDate(widget.day), style: AppText.label.copyWith(color: on))),
                IconButton(
                  tooltip: '설정',
                  style: IconButton.styleFrom(backgroundColor: AppColors.paper),
                  onPressed: () => SubPage.open(context, const Settings()),
                  icon: const Icon(Icons.settings_outlined, size: AppSize.icon, color: AppColors.ink),
                ),
              ]),
              const SizedBox(height: AppSpace.sm),
              if (v == null) ...[
                LineStagger(children: [for (final s in ['오늘 감사한 일', '세 가지']) FlowText(s, style: AppText.title.copyWith(color: on))]),
                const SizedBox(height: AppSize.photoGap),
              ] else
                Semantics(
                  button: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _open(e!),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const SizedBox(height: AppSpace.lg, width: double.infinity),
                      FlowText(v.text, style: AppText.verse.copyWith(color: on)),
                      const SizedBox(height: AppSpace.lg),
                      Text(fullRef(v.ref).keepAll, style: AppText.headline.copyWith(color: on)),
                      SizedBox(height: gap),
                    ]),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }

  List<Widget> _form(Entry? entry) => [
    for (var i = 0; i < 3; i++) ...[
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _f[i].requestFocus(),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.lg),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ExcludeSemantics(child: NumberColumn('${i + 1}')),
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
                decoration: InputDecoration(hint: TypewriterText(_hints[i][0], more: _hints[i].sublist(1), loop: true, delay: Duration(milliseconds: 700 * i), perChar: const Duration(milliseconds: 110), style: AppText.body.copyWith(color: AppColors.inkFaint)), border: InputBorder.none, counterText: '', isDense: true, contentPadding: const EdgeInsets.symmetric(vertical: AppSpace.sm)),
              ),
            ),
          ]),
        ),
      ),
      const Hairline(),
    ],
    const SizedBox(height: AppSpace.xl),
    MainButton(
      '감사 올리기',
      onTap: _busy ? null : _find,
      child: _busy
          ? Row(mainAxisSize: MainAxisSize.min, children: [
              const LinearSpinner(size: AppSize.icon, color: AppColors.onInk),
              const SizedBox(width: AppSpace.md),
              Flexible(child: Text('세 가지를 함께 읽고 있어요'.keepAll, style: AppText.body.copyWith(color: AppColors.onInk))),
            ])
          : null,
    ),
    if (_editing && !_busy) Center(child: TextAction('그만두기', color: AppColors.inkSoft, onTap: () => setState(() => _editing = false))),
  ];

  void _open(Entry e) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EntryPage(date: e.date)));

  List<Widget> _done(Entry e) => [
    LinkRow(e.prayer.isEmpty ? '묵상하고 기도 적기' : '말씀과 기도 다시 보기', onTap: () => _open(e)),
    for (var i = 0; i < 3; i++) ...[ThanksLine(i + 1, e.items[i]), const Hairline()],
    Center(
      child: TextAction('감사 고쳐 쓰기', color: AppColors.inkSoft, onTap: () {
        _fill(e.items);
        setState(() => _editing = true);
      }),
    ),
  ];
}
