import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

class CinSevenLogo extends StatelessWidget {
  final double width;
  final double height;
  final bool forceDarkAsset;

  const CinSevenLogo({
    super.key,
    this.width = 120,
    this.height = 34,
    this.forceDarkAsset = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = forceDarkAsset || Theme.of(context).brightness == Brightness.dark;
    final asset = isDark
        ? 'assets/brand/cin-seven-horizontal.svg'
        : 'assets/brand/cin-seven-horizontal-light.svg';
    return SvgPicture.asset(
      asset,
      width: width,
      height: height,
      fit: BoxFit.contain,
      semanticsLabel: 'CIN SEVEN',
    );
  }
}

class CinSevenMark extends StatelessWidget {
  final double size;

  const CinSevenMark({super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/brand/cin-seven-mark.svg',
      width: size,
      height: size,
      fit: BoxFit.contain,
      semanticsLabel: 'CIN SEVEN',
    );
  }
}
