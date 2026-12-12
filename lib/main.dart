import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/forgot_password_screen.dart';
import 'screens/login_screen.dart';
import 'services/supabase_config.dart';
import 'theme.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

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
    if (SupabaseConfig.enabled) {
      // A password-reset link opens the app with a recovery session.
      // Show the "Set a new password" page right away.
      _authSub = SupabaseConfig.client.auth.onAuthStateChange.listen((data) {
        if (data.event == AuthChangeEvent.passwordRecovery) {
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
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        darkTheme: buildDarkTheme(),
        themeMode: mode,
        home: const LoginScreen(),
      ),
    );
  }
}
