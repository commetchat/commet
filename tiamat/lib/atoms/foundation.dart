import 'package:flutter/material.dart';
import 'package:tiamat/config/style/theme_extensions.dart';

class Foundation extends StatelessWidget {
  const Foundation({
    required this.child,
    super.key,
    this.skipImages = false,
    this.offset = 0,
  });

  final double offset;
  final Widget child;
  final bool skipImages;
  @override
  Widget build(BuildContext context) {
    var data = Theme.of(context).extension<FoundationSettings>();

    var texture = data?.getTexture();
    var alignment = data?.settings.alignment ?? AlignmentGeometry.center;

    var size = MediaQuery.of(context).size;
    var finaloffset = offset - ((alignment as Alignment).x);

    return Container(
      color: data?.settings.color,
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          if (!skipImages && texture != null)
            Image(
              image: texture.image,
              fit: data?.settings.fit ?? BoxFit.cover,
              alignment: alignment == AlignmentGeometry.center
                  ? alignment.add(AlignmentGeometry.xy(offset, 0))
                  : alignment,
            ),
          Padding(
            padding: data?.settings.padding ?? EdgeInsets.zero,
            child: child,
          )
        ],
      ),
    );
  }
}
