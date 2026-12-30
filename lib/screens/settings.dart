import 'dart:convert';

import 'package:file_selector/file_selector.dart' as fs;
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../app_state.dart';
import '../data/journal.dart';
import '../services/reminder.dart';
import '../theme/tokens.dart';
import '../ui/line_break.dart';
import '../ui/motion.dart';
import '../ui/parts.dart';
import '../ui/time_sheet.dart';
import 'support.dart';

class Settings extends StatelessWidget {
  const Settings({super.key});

  Future<void> _remind(BuildContext context, int minutes) async {
    final app = AppScope.read(context), ok = await Reminder.schedule(minutes);
    if (ok) await app.setReminder(minutes);
    if (context.mounted) showAppSnack(context, ok ? '매일 ${koTime(minutes)}에 알려드릴게요' : '알림이 꺼져 있어요. 휴대폰 설정에서 켜 주세요');
  }

  Future<void> _export(BuildContext context) async {
    final app = AppScope.read(context), box = context.findRenderObject()! as RenderBox;
    if (app.entryCount == 0) return showAppSnack(context, '아직 내보낼 기록이 없어요');
    try {
      await SharePlus.instance.share(ShareParams(
        files: [XFile.fromData(utf8.encode(app.exportJson()), mimeType: 'application/json')],
        fileNameOverrides: ['gamsa_olim_${dayKey(DateTime.now())}.json'],
        sharePositionOrigin: box.localToGlobal(Offset.zero) & const Size(1, 1),
      ));
    } catch (e) {
      debugPrint('내보내기 실패: $e');
      if (context.mounted) showAppSnack(context, '내보내지 못했어요');
    }
  }

  Future<void> _import(BuildContext context) async {
    final app = AppScope.read(context);
    try {
      final f = await fs.openFile(acceptedTypeGroups: const [fs.XTypeGroup(label: '백업', extensions: ['json'], mimeTypes: ['application/json'], uniformTypeIdentifiers: ['public.json'])]);
      if (f == null) return;
      final n = await app.importJson(utf8.decode(await f.readAsBytes()));
      if (context.mounted) showAppSnack(context, n == 0 ? '새로 가져올 기록이 없어요' : '$n일의 기록을 가져왔어요');
    } on FormatException {
      if (context.mounted) showAppSnack(context, '감사올림에서 내보낸 파일이 아니에요');
    } catch (e) {
      debugPrint('가져오기 실패: $e');
      if (context.mounted) showAppSnack(context, '파일을 열지 못했어요');
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context), at = app.reminder;
    return ListView(padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.xl, AppSpace.xl, AppSpace.xxxl), children: [
      const FlowText('설정', style: AppText.title),
      const _Head('알림'),
      _Row(at == null ? '매일 알림 켜기' : '매일 ${koTime(at)}', at == null ? null : '바꾸기', () async {
        final m = await pickTime(context, at ?? 21 * 60 + 30);
        if (m != null && context.mounted) await _remind(context, m);
      }),
      if (at != null)
        _Row('알림 끄기', null, () async {
          await Reminder.cancel();
          await app.setReminder(null);
          if (context.mounted) showAppSnack(context, '알림을 껐어요');
        }),
      const _Head('기록 지키기'),
      const Padding(
        padding: EdgeInsets.only(bottom: AppSpace.md),
        child: FlowText('기록은 이 휴대폰에만 있어요. 휴대폰을 바꾸거나 앱을 지우기 전에 파일로 내보내 두세요.', style: AppText.caption),
      ),
      Builder(builder: (c) => _Row('파일로 내보내기', app.entryCount == 0 ? null : '${app.entryCount}일', () => _export(c))),
      _Row('파일에서 가져오기', null, () => _import(context)),
      const _Head('마음이 힘들 때'),
      const CallLine('자살예방상담전화', '109'),
      const Hairline(),
      const CallLine('정신건강위기상담전화', '1577-0199'),
      const Hairline(),
      const _Head('이 앱에 쓴 것'),
      const FlowText('성경 본문은 『성경전서 개역한글판』(대한성서공회)이에요. 말씀을 고르는 일은 휴대폰 안의 EmbeddingGemma\u00A02(Google, Apache 2.0)가 해요. 해설과 묵상 질문은 성경 본문이 아니에요.', style: AppText.caption),
      const SizedBox(height: AppSpace.md),
      const Hairline(),
      _Row('오픈소스 라이선스', null, () => showLicensePage(context: context, applicationName: '감사올림')),
    ]);
  }
}

class _Head extends StatelessWidget {
  const _Head(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(top: AppSpace.xxl, bottom: AppSpace.sm), child: FlowText(text, style: AppText.headline));
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, this.onTap);
  final String label;
  final String? value;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.button),
          child: Row(children: [Expanded(child: Text(label, style: AppText.body)), if (value != null) Text(value!, style: AppText.label)]),
        ),
        const Hairline(),
      ]),
    ),
  );
}
