import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase connection settings.
///
/// Pass them at build/run time so keys never get committed:
///
///   flutter run -d chrome --dart-define-from-file=env.json
///
/// or
///
///   flutter run -d chrome \
///     --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
///     --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-KEY
///
/// Use the *anon / publishable* key only. Never put the service_role key in the app.
/// If these are empty, the app falls back to the old on-device demo mode.
class SupabaseConfig {
  SupabaseConfig._();

  static const url = String.fromEnvironment('SUPABASE_URL');
  static const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool _initialized = false;

  /// Why Supabase is not being used (shown on the login screen), or null.
  static String? problem;

  /// True while the user is on the "Set a new password" page after opening
  /// a reset link. Stops the login screen from jumping into the app with the
  /// one-time recovery session.
  static bool passwordRecovery = false;

  /// True while the Forgot Password screen verifies an emailed code. The
  /// screen opens "Set a new password" itself, so the app-wide recovery
  /// listener in main.dart must not open a second copy.
  static bool recoveryHandledInApp = false;

  /// True only when keys were provided AND Supabase.initialize succeeded.
  static bool get enabled => _initialized;

  static Future<void> init() async {
    if (url.isEmpty || anonKey.isEmpty) {
      problem = 'Demo mode: no Supabase keys. Run with '
          '--dart-define-from-file=env.json';
      return;
    }
    if (url.contains('YOUR-PROJECT') || anonKey.startsWith('YOUR-')) {
      problem = 'Demo mode: env.json still has the placeholder keys.';
      return;
    }
    try {
      await Supabase.initialize(
          url: url.trim(), publishableKey: anonKey.trim());
      _initialized = true;
    } catch (e) {
      // A bad URL/key used to crash the app on start-up (white screen).
      // Fall back to demo mode and say why instead.
      problem = 'Could not start Supabase, using demo mode: $e';
      debugPrint(problem);
    }
  }

  static SupabaseClient get client => Supabase.instance.client;
}
