import 'dart:convert';

import 'package:flutter/material.dart';

import '../theme.dart';

/// Shows a dorm photo. The `image` column can hold a bundled asset path
/// (assets/images/...), a full https:// URL or a data: URI, so pick the right loader.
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
    if (src.isEmpty) return _placeholder(context);
    if (src.startsWith('data:image')) {
      // Photos picked in local demo mode are stored as base64 text.
      try {
        return Image.memory(
          base64Decode(src.substring(src.indexOf(',') + 1)),
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, __, ___) => _placeholder(context),
        );
      } catch (_) {
        return _placeholder(context);
      }
    }
    if (src.startsWith('http://') || src.startsWith('https://')) {
      return Image.network(
        src,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _placeholder(context),
      );
    }
    return Image.asset(
      src,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => _placeholder(context),
    );
  }

  Widget _placeholder(BuildContext context) => Container(
        width: width,
        height: height,
        color: context.pal.fieldFill,
        alignment: Alignment.center,
        child: Icon(Icons.home_work_outlined,
            size: 36, color: context.pal.deep),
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
