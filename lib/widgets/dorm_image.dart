import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Shows a dorm photo. The `image` column can hold a bundled asset path
/// (assets/images/...) or a full https:// URL, so pick the right loader.
/// `Image.asset` with a URL (or a missing asset) used to throw and show a
/// red error box.
class DormImage extends StatelessWidget {
  final String? source;
  final double? width;
  final double? height;
  final BoxFit fit;

  const DormImage(
    this.source, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final src = (source ?? '').trim();
    if (src.isEmpty) return _placeholder();
    if (src.startsWith('http://') || src.startsWith('https://')) {
      return Image.network(
        src,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }
    return Image.asset(
      src,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => _placeholder(),
    );
  }

  Widget _placeholder() => Container(
        width: width,
        height: height,
        color: AppColors.fieldFill,
        alignment: Alignment.center,
        child: const Icon(Icons.home_work_outlined,
            size: 36, color: AppColors.darkBlue),
      );
}

/// "3,200" style thousands separators.
String formatPeso(int n) {
  final negative = n < 0;
  final str = n.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < str.length; i++) {
    if (i > 0 && (str.length - i) % 3 == 0) buf.write(',');
    buf.write(str[i]);
  }
  return negative ? '-$buf' : buf.toString();
}
