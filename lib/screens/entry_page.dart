import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/journal.dart';
import '../engine/engine.dart';
import '../theme/photo.dart';
import '../theme/tokens.dart';
import '../ui/line_break.dart';
import '../ui/motion.dart';
import '../ui/parts.dart';
import '../ui/text_anim.dart';
import '../ui/photo_field.dart';
import 'share_sheet.dart';
import 'support.dart';

/// 하루의 말씀. 방금 찾았을 때와 지난 기록을 볼 때 같은 화면을 쓴다.
class EntryPage extends StatefulWidget {
  const EntryPage({super.key, required this.date, this.found});
  final String date;
  final Found? found;
  @override
  State<EntryPage> createState() => _EntryPageState();
}

class _EntryPageState extends State<EntryPage> {
  late final AppState _app = AppScope.read(context);
  late final _prayer = TextEditingController(text: _entry?.prayer ?? '');
  int _pick = 0;

  Entry? get _entry => _app.entryOn(DateTime.parse(widget.date));

  @override
  void dispose() {
    _prayer.dispose();
    super.dispose();
  }

  Future<bool> _savePrayer() async {
    final e = _entry, text = _prayer.text.trim();
    if (e == null || e.prayer == text) return true;
    try {
      await _app.put(e.copyWith(prayer: text));
      return true;
    } catch (err) {
      debugPrint('기도 저장 실패: $err');
      if (mounted) showAppSnack(context, '저장하지 못했어요. 남은 용량을 확인해 주세요');
      return false;
    }
  }

  Future<void> _another() async {
    final r = widget.found!.ranking, e = _entry!;
    _pick = (_pick + 1) % r.length;
    await _app.put(e.copyWith(verse: r[_pick].ref));
  }

  Future<void> _delete() async {
    final yes = await showAppPopup<bool>(
      context,
      (c) => Padding(
        padding: const EdgeInsets.all(AppSpace.xl),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const FlowText('이날의 기록을 지울까요?', style: AppText.headline),
          const SizedBox(height: AppSpace.sm),
          const FlowText('감사와 기도가 함께 지워지고 되돌릴 수 없어요.', style: AppText.body),
          const SizedBox(height: AppSpace.xl),
          MainButton('지우기', color: AppColors.danger, onTap: () => Navigator.pop(c, true)),
          Center(child: TextAction('그대로 두기', onTap: () => Navigator.pop(c, false))),
        ]),
      ),
    );
    if (yes != true || !mounted) return;
    final e = _entry;
    Navigator.of(context).pop();
    if (e != null) await _app.remove(e);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context), e = app.entryOn(DateTime.parse(widget.date));
    final v = e == null ? null : app.verse(e.verse);
    if (e == null || v == null) return const Scaffold(body: SizedBox());
    final photo = Photo.of(v), on = photo.on, found = widget.found;
    final links = found?.level == Level.normal ? found!.links[v.ref] ?? const <int>[] : const <int>[];
    return PopScope(
      onPopInvokedWithResult: (_, _) => _entry == null ? null : _savePrayer(),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: photo.bars,
        child: Scaffold(
          body: ListView(padding: EdgeInsets.zero, children: [
            PhotoField(
              photo: photo,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: MediaQuery.sizeOf(context).height * .68),
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.sm, AppSpace.xl, AppSpace.sm),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        TextAction('닫기', color: on, onTap: () => Navigator.of(context).pop()),
                        const SizedBox(width: AppSpace.lg),
                        Flexible(child: FlowText(koDate(e.day), textAlign: TextAlign.end, style: AppText.label.copyWith(color: on))),
                      ]),
                      Padding(
                        padding: EdgeInsets.only(top: AppSpace.xxl, bottom: MediaQuery.textScalerOf(context).scale(AppSize.verseGap)),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          if (found != null) BlurInText(v.text.keepAll, key: ValueKey(v.ref), style: _verseStyle(v.text, on)) else FlowText(v.text, style: _verseStyle(v.text, on)),
                          const SizedBox(height: AppSpace.xl),
                          FlowText(fullRef(v.ref), style: AppText.headline.copyWith(color: on)),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.sm, AppSpace.xl, AppSpace.xxxl),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Wrap(alignment: WrapAlignment.center, spacing: AppSpace.xl, children: [
                  TextAction(
                    app.isFavorite(v.ref) ? '간직함' : '간직하기',
                    color: AppColors.ink,
                    icon: SpringPop(active: app.isFavorite(v.ref), child: Icon(app.isFavorite(v.ref) ? Icons.bookmark : Icons.bookmark_border, size: AppSize.icon, color: AppColors.ink)),
                    onTap: () => app.toggleFavorite(v.ref),
                  ),
                  TextAction('카드로 나누기', color: AppColors.ink, onTap: () => showVerseCard(context, v)),
                  if (found != null && found.ranking.length > 1) TextAction('다른 말씀', color: AppColors.ink, onTap: _another),
                ]),
                const Hairline(),
                const SizedBox(height: AppSpace.xl),
                if (found != null && !found.matched) ...[
                  const FlowText('이번에는 감사를 읽지 못해서, 누구나 읽기 좋은 말씀을 가져왔어요.', style: AppText.caption),
                  const SizedBox(height: AppSpace.lg),
                ],
                // 의심 단계는 평범한 날도 자주 걸려서 상담 안내는 뚜렷·위기에만 보인다
                if (found != null && (found.level == Level.hard || found.level == Level.crisis)) ...[SupportNote(crisis: found.level == Level.crisis), const SizedBox(height: AppSpace.xl)],
                FlowText(links.isEmpty ? (DateUtils.isSameDay(e.day, DateTime.now()) ? '오늘의 감사' : '이날의 감사') : links.length == 3 ? '세 가지 감사에 닿은 말씀' : '${links.map((i) => i + 1).join(', ')}번 감사에 닿은 말씀', style: AppText.headline),
                const SizedBox(height: AppSpace.sm),
                for (var i = 0; i < 3; i++) ...[ThanksLine(i + 1, e.items[i]), const Hairline()],
                const SizedBox(height: AppSpace.xxl),
                const FlowText('앞뒤 말씀', style: AppText.headline),
                const SizedBox(height: AppSpace.md),
                VerseContext(v),
                const SizedBox(height: AppSpace.xxl),
                const FlowText('기도', style: AppText.headline),
                const SizedBox(height: AppSpace.md),
                FlowText(v.question, style: AppText.body),
                const SizedBox(height: AppSpace.md),
                Container(
                  decoration: BoxDecoration(color: AppColors.card, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(AppSize.radius)),
                  child: TextField(
                    controller: _prayer,
                    minLines: 5,
                    maxLines: 12,
                    maxLength: 2000,
                    style: AppText.body,
                    decoration: InputDecoration(hint: TypewriterText('하나님, 오늘은', loop: true, perChar: const Duration(milliseconds: 140), style: AppText.body.copyWith(color: AppColors.inkFaint)), border: InputBorder.none, counterText: '', contentPadding: const EdgeInsets.all(AppSpace.lg)),
                  ),
                ),
                const SizedBox(height: AppSpace.lg),
                MainButton('기도 올리기', onTap: () async {
                  FocusManager.instance.primaryFocus?.unfocus();
                  if (await _savePrayer() && context.mounted) showAppSnack(context, '기도를 적어 두었어요');
                }),
                const SizedBox(height: AppSpace.lg),
                Center(child: TextAction('이날의 기록 지우기', color: AppColors.inkFaint, onTap: _delete)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  static TextStyle _verseStyle(String t, Color c) => (t.length < 50 ? AppText.verseLarge : t.length < 100 ? AppText.verse : AppText.verseMedium).copyWith(color: c);
}

/// 앞뒤 구절 사이에 놓인 말씀과 해설
class VerseContext extends StatelessWidget {
  const VerseContext(this.v, {super.key});
  final Verse v;
  @override
  Widget build(BuildContext context) {
    final soft = AppText.verseSmall.copyWith(color: AppColors.inkFaint);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final b in v.before) FlowText('${b.n}  ${b.text}', style: soft),
      Padding(padding: const EdgeInsets.symmetric(vertical: AppSpace.sm), child: FlowText('${v.ref.split(':').last}  ${v.text}', style: AppText.verseSmall.copyWith(fontWeight: FontWeight.w800))),
      for (final a in v.after) FlowText('${a.n}  ${a.text}', style: soft),
      const SizedBox(height: AppSpace.lg),
      FlowText(v.context, style: AppText.body),
    ]);
  }
}
