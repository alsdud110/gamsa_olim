import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'line_break.dart';
import 'motion.dart';
import 'parts.dart';

/// 30분 단위 시각 고르기
Future<int?> pickTime(BuildContext context, int now) {
  var picked = now;
  return showAppSheet<int>(
    context,
    (c) => Padding(
      padding: const EdgeInsets.all(AppSpace.xl),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const FlowText('알림 시각', style: AppText.headline),
        SizedBox(
          height: AppSize.wheel,
          child: ListWheelScrollView.useDelegate(
            controller: FixedExtentScrollController(initialItem: now ~/ 30),
            itemExtent: AppSize.tap,
            physics: const FixedExtentScrollPhysics(),
            overAndUnderCenterOpacity: .35,
            onSelectedItemChanged: (i) => picked = i % 48 * 30,
            childDelegate: ListWheelChildLoopingListDelegate(children: [for (var i = 0; i < 48; i++) Center(child: Text(koTime(i * 30), style: AppText.headline))]),
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        MainButton('이 시각으로', onTap: () => Navigator.pop(c, picked)),
      ]),
    ),
  );
}
