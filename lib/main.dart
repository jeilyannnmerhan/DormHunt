import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/forgot_password_screen.dart';
import 'screens/login_screen.dart';
import 'services/supabase_config.dart';
import 'theme.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> appMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseConfig.init();
  await AppTheme.load();
  runApp(const DormHuntApp());
}

class DormHuntApp extends StatefulWidget {
  const DormHuntApp({super.key});

  @override
  State<DormHuntApp> createState() => _DormHuntAppState();
}

class _DormHuntAppState extends State<DormHuntApp> {
  StreamSubscription<AuthState>? _authSub;

  @override
  void initState() {
    super.initState();
    _showLinkErrorIfAny();
    if (SupabaseConfig.enabled) {
      // A password-reset link opens the app with a recovery session.
      // Show the "Set a new password" page right away.
      _authSub = SupabaseConfig.client.auth.onAuthStateChange.listen((data) {
        if (data.event == AuthChangeEvent.passwordRecovery &&
            !SupabaseConfig.recoveryHandledInApp) {
          // Flag first, so the login screen doesn't open the app with the
          // one-time recovery session while this page is loading.
          SupabaseConfig.passwordRecovery = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            SupabaseConfig.passwordRecovery = false;
            _openResetPassword();
          });
          WidgetsBinding.instance.scheduleFrame();
        }
      }, onError: (_) {});
    }
  }

  /// A reset link that expired or was already used comes back as
  /// `?error=...&error_code=otp_expired` (or in the # part). Tell the user
  /// instead of silently opening the app.
  void _showLinkErrorIfAny() {
    final params = <String, String>{...Uri.base.queryParameters};
    try {
      final fragment = Uri.base.fragment;
      if (fragment.contains('=')) params.addAll(Uri.splitQueryString(fragment));
    } catch (_) {}
    if (!params.containsKey('error') && !params.containsKey('error_code')) {
      return;
    }
    final code = params['error_code'] ?? params['error'] ?? '';
    final message = code.contains('expired') || code.contains('otp')
        ? 'This password reset link has expired or was already used. '
            'Go to Forgot password? and request a new one, then open the '
            'newest email and click its link once.'
        : (params['error_description'] ?? 'This link could not be used.');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // A SnackBar on the app-wide messenger stays visible while the app
      // moves from the login screen to the home screen.
      appMessengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 12),
          action: SnackBarAction(label: 'OK', onPressed: () {}),
        ),
      );
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  void _openResetPassword() {
    if (SupabaseConfig.passwordRecovery) return; // already showing
    SupabaseConfig.passwordRecovery = true;
    appNavigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const ResetPasswordScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilds the whole app when the Dark Mode switch in Settings changes.
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.mode,
      builder: (context, mode, _) => MaterialApp(
        title: 'DormHunt',
        navigatorKey: appNavigatorKey,
        scaffoldMessengerKey: appMessengerKey,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        darkTheme: buildDarkTheme(),
        themeMode: mode,
        home: const LoginScreen(),
      ),
    );
  }
}
