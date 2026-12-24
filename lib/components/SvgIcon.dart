import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Іконка з assets/svg, яка, як і звичайна Icon, бере колір від кнопки.
class SvgIcon extends StatelessWidget {
  final String asset;
  final double size;

  const SvgIcon(this.asset, {super.key, this.size = 24});

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
        asset,
        width: size,
        height: size,
        colorFilter: ColorFilter.mode(
            IconTheme.of(context).color ?? Colors.white, BlendMode.srcIn),
      );
}
