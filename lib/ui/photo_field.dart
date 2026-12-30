import 'package:material_ui/material_ui.dart';

import '../theme/photo.dart';

/// 사진 위에 글이 앉는 면
class PhotoField extends StatelessWidget {
  const PhotoField({super.key, required this.photo, required this.child, this.alignment = Alignment.bottomCenter});
  final Photo photo;
  final Alignment alignment;
  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: photo.tone,
    child: Stack(children: [
      Positioned.fill(child: Image.asset(photo.asset, fit: BoxFit.cover, alignment: alignment, gaplessPlayback: true, excludeFromSemantics: true)),
      DefaultTextStyle.merge(style: TextStyle(color: photo.on), child: child),
    ]),
  );
}
