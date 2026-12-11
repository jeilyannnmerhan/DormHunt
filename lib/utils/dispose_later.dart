import 'package:flutter/widgets.dart';

/// Disposes text controllers used by a dialog once its closing animation has
/// finished. Disposing them right after `showDialog` returns makes Flutter
/// throw "A TextEditingController was used after being disposed" because the
/// dialog is still on screen for a few hundred milliseconds.
void disposeLater(List<ChangeNotifier> notifiers) {
  Future<void>.delayed(const Duration(milliseconds: 600), () {
    for (final n in notifiers) {
      n.dispose();
    }
  });
}
