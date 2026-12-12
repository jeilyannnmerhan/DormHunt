import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dormhunt/main.dart';
import 'package:dormhunt/screens/forgot_password_screen.dart';
import 'package:dormhunt/screens/settings_screen.dart';
import 'package:dormhunt/theme.dart';

void main() {
  // The login screen reads/writes local storage on start-up.
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppTheme.mode.value = ThemeMode.light;
  });

  testWidgets('Login screen loads with both roles', (tester) async {
    await tester.pumpWidget(const DormHuntApp());
    await tester.pumpAndSettle();

    expect(find.text('Student'), findsWidgets);
    expect(find.text('Dorm Owner'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
  });

  testWidgets('Dorm Owner role tab switches the sign-in button', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DormHuntApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dorm Owner').first);
    await tester.pumpAndSettle();

    expect(find.text('Sign in as Owner'), findsOneWidget);
  });

  testWidgets('Forgot password opens its own page', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DormHuntApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();

    expect(find.byType(ForgotPasswordScreen), findsOneWidget);
    expect(find.text('Forgot your password?'), findsOneWidget);
    expect(find.text('Back to sign in'), findsOneWidget);
  });

  testWidgets('Reset form checks that both passwords match', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(
      home: ForgotPasswordScreen(initialEmail: 'student@example.com'),
    ));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(1), 'secret123');
    await tester.enterText(fields.at(2), 'secret124');
    await tester.tap(find.text('Reset password'));
    await tester.pumpAndSettle();

    expect(find.text('The passwords don\'t match'), findsOneWidget);
  });

  testWidgets('Dark mode switch in Settings changes the whole app live',
      (tester) async {
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DormHuntApp());
    await tester.pumpAndSettle();

    final nav = appNavigatorKey.currentState!;
    nav.push(MaterialPageRoute(
        builder: (_) => const SettingsScreen(roleLabel: 'Student')));
    await tester.pumpAndSettle();

    Color pageColor() =>
        tester.widget<Scaffold>(find.byType(Scaffold).last).backgroundColor!;
    expect(pageColor(), AppPalette.light.bg);

    expect(find.text('Dark Mode'), findsOneWidget);
    final darkSwitch = find.byType(Switch).at(3); // 4th toggle = Dark Mode
    await tester.tap(darkSwitch);
    await tester.pumpAndSettle();

    expect(AppTheme.isDark, isTrue);
    expect(pageColor(), AppPalette.dark.bg);

    // The choice is saved, so it survives a restart.
    AppTheme.mode.value = ThemeMode.light;
    await AppTheme.load();
    expect(AppTheme.isDark, isTrue);
  });

  testWidgets('Login screen follows a saved dark mode choice', (tester) async {
    SharedPreferences.setMockInitialValues({'settings_dark_mode': true});
    await AppTheme.load();

    await tester.pumpWidget(const DormHuntApp());
    await tester.pumpAndSettle();

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, AppPalette.dark.bg);
  });
}
