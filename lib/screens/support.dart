import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/tokens.dart';
import '../ui/line_break.dart';
import '../ui/motion.dart';
import '../ui/parts.dart';

/// 힘든 날일 수 있을 때 조용히 곁에 두는 안내. 왜 보이는지 단정하지 않는다.
class SupportNote extends StatelessWidget {
  const SupportNote({super.key});
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(AppSize.radius)),
    child: const Padding(
      padding: EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.lg, AppSpace.lg, AppSpace.xs),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        FlowText('혼자 견디기 버거운 날이면 전화해도 괜찮아요. 밤에도 받아요.', style: AppText.body),
        CallLine('자살예방상담전화', '109'),
      ]),
    ),
  );
}

class CallLine extends StatelessWidget {
  const CallLine(this.name, this.number, {super.key});
  final String name, number;
  @override
  Widget build(BuildContext context) => TextAction('$name  $number', icon: const Icon(Icons.call_outlined, size: AppSize.icon, color: AppColors.ink), onTap: () async {
    var ok = false;
    try {
      ok = await launchUrl(Uri(scheme: 'tel', path: number));
    } catch (e) {
      debugPrint('전화 연결 실패: $e');
    }
    if (!ok && context.mounted) showAppSnack(context, '전화를 열지 못했어요. $number번으로 걸어 주세요');
  });
}
