import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'line_break.dart';

const _weekdays = ['월', '화', '수', '목', '금', '토', '일'];
String koDate(DateTime d) => '${d.month}월 ${d.day}일 ${_weekdays[d.weekday - 1]}요일';
String koHalf(int m) => m < 720 ? '오전' : '오후';
String koTime(int m) => '${koHalf(m)} ${(m ~/ 60 + 11) % 12 + 1}시${m % 60 == 0 ? '' : ' ${m % 60}분'}';

const _books = {
  '창': '창세기', '출': '출애굽기', '신': '신명기', '수': '여호수아', '왕상': '열왕기상', '시': '시편', '잠': '잠언', '전': '전도서', '아': '아가', '사': '이사야', '애': '예레미야애가',
  '나': '나훔', '합': '하박국', '습': '스바냐', '마': '마태복음', '막': '마가복음', '요': '요한복음', '행': '사도행전', '롬': '로마서', '고전': '고린도전서', '고후': '고린도후서', '갈': '갈라디아서',
  '엡': '에베소서', '빌': '빌립보서', '골': '골로새서', '살전': '데살로니가전서', '딤전': '디모데전서', '몬': '빌레몬서', '히': '히브리서', '약': '야고보서', '벧전': '베드로전서', '요일': '요한일서', '요삼': '요한삼서', '계': '요한계시록',
};

/// 시128:3 → 시편 128:3
String fullRef(String ref) {
  final m = RegExp(r'^([가-힣]+)(.+)$').firstMatch(ref)!;
  return '${_books[m[1]] ?? m[1]} ${m[2]}';
}

class Hairline extends StatelessWidget {
  const Hairline({super.key});
  @override
  Widget build(BuildContext context) => const ColoredBox(color: AppColors.line, child: SizedBox(height: 1, width: double.infinity));
}

/// 탭 위로 여는 화면. 위에 닫기만 있다
class SubPage extends StatelessWidget {
  const SubPage({super.key, required this.child});
  final Widget child;

  static Future<void> open(BuildContext context, Widget child) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SubPage(child: child)));

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.fromLTRB(AppSpace.xl, AppSpace.sm, AppSpace.xl, 0), child: TextAction('닫기', onTap: () => Navigator.of(context).pop())),
        Expanded(child: child),
      ]),
    ),
  );
}

/// 꽉 찬 주 버튼
class MainButton extends StatelessWidget {
  const MainButton(this.label, {super.key, required this.onTap, this.color, this.onColor, this.child});
  final String label;
  final VoidCallback? onTap;
  final Color? color, onColor;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    child: Material(
      color: color ?? AppColors.ink,
      borderRadius: BorderRadius.circular(AppSize.radius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSize.radius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.button),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
            child: Center(child: child ?? FitLine(label, style: AppText.body.copyWith(fontWeight: FontWeight.w600, color: onColor ?? AppColors.onInk))),
          ),
        ),
      ),
    ),
  );
}

/// 글자만 있는 보조 버튼. 누르는 자리는 48 이상
class TextAction extends StatelessWidget {
  const TextAction(this.label, {super.key, required this.onTap, this.color = AppColors.ink, this.icon});
  final String label;
  final VoidCallback? onTap;
  final Color color;
  final Widget? icon;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSize.tap, minWidth: AppSize.tap),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[icon!, const SizedBox(width: AppSpace.sm)],
          Flexible(child: Text(label.keepAll, style: AppText.label.copyWith(color: color))),
        ]),
      ),
    ),
  );
}

/// 글 앞에 서는 번호 칸. 글자를 키우면 칸도 넓어져 글과 붙지 않는다
class NumberColumn extends StatelessWidget {
  const NumberColumn(this.text, {super.key, this.style = AppText.numeral, this.width = AppSize.number});
  final String text;
  final TextStyle style;
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: MediaQuery.textScalerOf(context).scale(width).clamp(width, width * 1.6),
    child: Padding(padding: const EdgeInsets.only(right: AppSpace.sm), child: FitLine(text, style: style)),
  );
}

/// 누르는 줄 하나. 오른쪽에 값이 온다
class LinkRow extends StatelessWidget {
  const LinkRow(this.label, {super.key, this.value, required this.onTap});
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
          child: Row(children: [Expanded(child: Text(label.keepAll, style: AppText.body)), if (value != null) Text(value!, style: AppText.label)]),
        ),
        const Hairline(),
      ]),
    ),
  );
}

/// 큰 숫자 하나와 감사 한 줄
class ThanksLine extends StatelessWidget {
  const ThanksLine(this.n, this.text, {super.key, this.color});
  final int n;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpace.lg),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      NumberColumn('$n', style: AppText.numeral.copyWith(color: color)),
      Expanded(child: Padding(padding: const EdgeInsets.only(top: AppSpace.xs), child: FlowText(text, style: AppText.body))),
    ]),
  );
}
