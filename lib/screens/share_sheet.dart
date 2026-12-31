import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../engine/engine.dart';
import '../theme/photo.dart';
import '../theme/tokens.dart';
import '../ui/line_break.dart';
import '../ui/motion.dart';
import '../ui/parts.dart';
import '../ui/photo_field.dart';

/// 감사 내용은 담지 않고 말씀만 카드로 만든다.
Future<void> showVerseCard(BuildContext context, Verse v) {
  final photo = Photo.of(v);
  final key = GlobalKey();
  return showAppSheet<void>(
    context,
    (c) => SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpace.xl),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        RepaintBoundary(
          key: key,
          child: AspectRatio(
            aspectRatio: 4 / 5,
            child: MediaQuery.withNoTextScaling(
              child: PhotoField(
                photo: photo,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpace.xxl),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Flexible(
                      flex: 3,
                      child: LayoutBuilder(
                        builder: (_, b) => FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.topLeft,
                          child: SizedBox(width: b.maxWidth, child: FlowText(v.text, style: (v.text.length < 50 ? AppText.verse : AppText.verseMedium).copyWith(color: photo.on))),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.md),
                    Text('${fullRef(v.ref)}  개역한글'.keepAll, style: AppText.label.copyWith(color: photo.on)),
                    Text('감사올림', style: AppText.label.copyWith(fontFamily: AppText.serif, color: photo.on)),
                    const Spacer(flex: 2),
                  ]),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        Builder(
          builder: (b) => MainButton('카드 보내기', onTap: () async {
            try {
              final box = b.findRenderObject()! as RenderBox;
              final img = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 3);
              final png = (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
              img.dispose();
              await SharePlus.instance.share(ShareParams(
                files: [XFile.fromData(png, mimeType: 'image/png')],
                fileNameOverrides: ['gamsa_olim.png'],
                sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
              ));
            } catch (e) {
              debugPrint('카드 공유 실패: $e');
              if (b.mounted) showAppSnack(b, '카드를 보내지 못했어요');
            }
          }),
        ),
      ]),
    ),
  );
}
